import * as cdk from 'aws-cdk-lib';
import { Construct } from 'constructs';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as rds from 'aws-cdk-lib/aws-rds';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as dynamodb from 'aws-cdk-lib/aws-dynamodb';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as ecs from 'aws-cdk-lib/aws-ecs';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as ecr from 'aws-cdk-lib/aws-ecr';
import * as elbv2 from 'aws-cdk-lib/aws-elasticloadbalancingv2';

export class InfrastructureStack extends cdk.Stack {
  constructor(scope: Construct, id: string, props?: cdk.StackProps) {
    super(scope, id, props);

    const appName =
      this.node.tryGetContext('appName') ??
      'uis-go';
    const env =
      this.node.tryGetContext('env') ??
      'dev';
    const resourcePrefix = `${appName}-${env}`;

    const vpc = new ec2.Vpc(this, 'UISGoVpc', {
      vpcName: `${resourcePrefix}-vpc`,
      natGateways: 1,
      maxAzs: 2,
    });

    const dbSecurityGroup = new ec2.SecurityGroup(this, 'DbSecurityGroup', {
      vpc,
      description: 'Allow internal access to the RDS Postgres instance',
      allowAllOutbound: true,
    });
    dbSecurityGroup.addIngressRule(dbSecurityGroup, ec2.Port.tcp(5432));
    dbSecurityGroup.addIngressRule(ec2.Peer.ipv4('191.104.227.37/32'), ec2.Port.tcp(5432));

    const dbSecret = new rds.DatabaseSecret(this, 'DbCredentialsSecret', {
      secretName: `${resourcePrefix}/database/postgres`,
      username: 'uisgo_admin',
    });

    const dbInstance = new rds.DatabaseInstance(this, 'PostgresInstance', {
      vpc,
      vpcSubnets: {
        subnetType: ec2.SubnetType.PUBLIC,
      },
      instanceIdentifier: `${resourcePrefix}-postgres`,
      engine: rds.DatabaseInstanceEngine.postgres({
        version: rds.PostgresEngineVersion.VER_16_6,
      }),
      instanceType: ec2.InstanceType.of(
        ec2.InstanceClass.T3,
        ec2.InstanceSize.MICRO,
      ),
      credentials: rds.Credentials.fromSecret(dbSecret),
      multiAz: false,
      allocatedStorage: 20,
      storageEncrypted: true,
      backupRetention: cdk.Duration.days(3),
      securityGroups: [dbSecurityGroup],
      deleteAutomatedBackups: true,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      deletionProtection: false,
      publiclyAccessible: true,
      databaseName: 'uisgo',
    });

    const coinsTable = new dynamodb.Table(this, 'CoinsLedgerTable', {
      tableName: `${resourcePrefix}-coins-ledger`,
      partitionKey: { name: 'userId', type: dynamodb.AttributeType.STRING },
      sortKey: { name: 'entryId', type: dynamodb.AttributeType.STRING },
      billingMode: dynamodb.BillingMode.PAY_PER_REQUEST,
      pointInTimeRecovery: true,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
    });
    coinsTable.addGlobalSecondaryIndex({
      indexName: 'createdAtIndex',
      partitionKey: { name: 'userId', type: dynamodb.AttributeType.STRING },
      sortKey: { name: 'createdAt', type: dynamodb.AttributeType.STRING },
    });

    const moodsTable = new dynamodb.Table(this, 'MoodsTable', {
      tableName: `${resourcePrefix}-user-moods`,
      partitionKey: { name: 'userId', type: dynamodb.AttributeType.STRING },
      sortKey: { name: 'timestamp', type: dynamodb.AttributeType.STRING },
      billingMode: dynamodb.BillingMode.PAY_PER_REQUEST,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      pointInTimeRecovery: true,
    });

    const mediaBucket = new s3.Bucket(this, 'MediaBucket', {
      bucketName: `${resourcePrefix}-${cdk.Aws.ACCOUNT_ID}-media`,
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ALL,
      encryption: s3.BucketEncryption.S3_MANAGED,
      versioned: false,
      lifecycleRules: [
        {
          abortIncompleteMultipartUploadAfter: cdk.Duration.days(7),
        },
      ],
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      autoDeleteObjects: true,
    });

    const openAiSecret = new secretsmanager.Secret(this, 'OpenAiApiKeySecret', {
      secretName: `${resourcePrefix}/openai/api-key`,
      description: 'Clave API de OpenAI para Chat Go',
    });

    const jwtSecret = new secretsmanager.Secret(this, 'JwtSecret', {
      secretName: `${resourcePrefix}/auth/jwt`,
      description: 'Secreto para la firma de tokens JWT',
      generateSecretString: {
        excludePunctuation: true,
        passwordLength: 48,
      },
    });

    const mapsApiKeySecret = new secretsmanager.Secret(this, 'MapsApiKeySecret', {
      secretName: `${resourcePrefix}/maps/api-key`,
      description: 'API Key del proveedor de mapas (Google Maps / Mapbox)',
    });

    const backendRepository = new ecr.Repository(this, 'BackendRepository', {
      repositoryName: `${resourcePrefix}-backend`,
      imageScanOnPush: true,
      lifecycleRules: [
        {
          maxImageCount: 5,
        },
      ],
      removalPolicy: cdk.RemovalPolicy.DESTROY,
    });

    const cluster = new ecs.Cluster(this, 'BackendCluster', {
      vpc,
      clusterName: `${resourcePrefix}-cluster`,
    });

    const taskExecutionRole = new iam.Role(this, 'BackendTaskExecutionRole', {
      assumedBy: new iam.ServicePrincipal('ecs-tasks.amazonaws.com'),
      managedPolicies: [
        iam.ManagedPolicy.fromAwsManagedPolicyName('service-role/AmazonECSTaskExecutionRolePolicy'),
      ],
    });

    const taskRole = new iam.Role(this, 'BackendTaskRole', {
      assumedBy: new iam.ServicePrincipal('ecs-tasks.amazonaws.com'),
      description: 'Permite al backend acceder a secretos, S3 y DynamoDB',
    });

    mediaBucket.grantReadWrite(taskRole);
    coinsTable.grantReadWriteData(taskRole);
    moodsTable.grantReadWriteData(taskRole);
    dbSecret.grantRead(taskRole);
    openAiSecret.grantRead(taskRole);
    jwtSecret.grantRead(taskRole);
    mapsApiKeySecret.grantRead(taskRole);

    const logGroup = new logs.LogGroup(this, 'BackendLogGroup', {
      logGroupName: `/aws/ecs/${resourcePrefix}/backend`,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      retention: logs.RetentionDays.ONE_MONTH,
    });

    const taskDefinition = new ecs.FargateTaskDefinition(this, 'BackendTaskDefinition', {
      cpu: 512,
      memoryLimitMiB: 1024,
      executionRole: taskExecutionRole,
      taskRole,
    });

    const container = taskDefinition.addContainer('BackendContainer', {
      containerName: 'uis-go-backend',
      image: ecs.ContainerImage.fromEcrRepository(backendRepository, 'latest'),
      logging: ecs.LogDriver.awsLogs({
        logGroup,
        streamPrefix: 'backend',
      }),
      environment: {
        APP_ENV: env,
        AWS_REGION: cdk.Stack.of(this).region,
        MEDIA_BUCKET_NAME: mediaBucket.bucketName,
        COINS_LEDGER_TABLE: coinsTable.tableName,
        USER_MOODS_TABLE: moodsTable.tableName,
        DATABASE_HOST: dbInstance.instanceEndpoint.hostname,
        DATABASE_PORT: '5432',
        DATABASE_NAME: 'uisgo',
      },
      secrets: {
        DATABASE_USER: ecs.Secret.fromSecretsManager(dbSecret, 'username'),
        DATABASE_PASSWORD: ecs.Secret.fromSecretsManager(dbSecret, 'password'),
        OPENAI_API_KEY: ecs.Secret.fromSecretsManager(openAiSecret),
        JWT_SECRET: ecs.Secret.fromSecretsManager(jwtSecret),
        MAPS_API_KEY: ecs.Secret.fromSecretsManager(mapsApiKeySecret),
      },
    });
    container.addPortMappings({
      containerPort: 8000,
    });

    const serviceSecurityGroup = new ec2.SecurityGroup(this, 'BackendServiceSecurityGroup', {
      vpc,
      description: 'Allow only ALB traffic to reach the ECS service',
      allowAllOutbound: true,
    });

    const fargateService = new ecs.FargateService(this, 'BackendService', {
      cluster,
      serviceName: `${resourcePrefix}-backend`,
      taskDefinition,
      desiredCount: 1,
      assignPublicIp: false,
      securityGroups: [serviceSecurityGroup],
      vpcSubnets: {
        subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS,
      },
    });

    const albSecurityGroup = new ec2.SecurityGroup(this, 'AlbSecurityGroup', {
      vpc,
      allowAllOutbound: true,
      description: 'Allow public HTTP traffic to the ALB',
    });
    albSecurityGroup.addIngressRule(ec2.Peer.anyIpv4(), ec2.Port.tcp(80));

    serviceSecurityGroup.addIngressRule(albSecurityGroup, ec2.Port.tcp(8000));
    dbSecurityGroup.addIngressRule(serviceSecurityGroup, ec2.Port.tcp(5432));

    const loadBalancer = new elbv2.ApplicationLoadBalancer(this, 'BackendAlb', {
      vpc,
      internetFacing: true,
      loadBalancerName: `${resourcePrefix}-alb`,
      securityGroup: albSecurityGroup,
    });

    const listener = loadBalancer.addListener('HttpListener', {
      port: 80,
      open: true,
    });

    listener.addTargets('EcsTargets', {
      port: 8000,
      targets: [fargateService],
      healthCheck: {
        path: '/health',
        healthyHttpCodes: '200-399',
        healthyThresholdCount: 2,
        unhealthyThresholdCount: 5,
        interval: cdk.Duration.seconds(30),
        timeout: cdk.Duration.seconds(5),
      },
    });

    const scalableTarget = fargateService.autoScaleTaskCount({
      minCapacity: 1,
      maxCapacity: 4,
    });
    scalableTarget.scaleOnCpuUtilization('CpuScaling', {
      targetUtilizationPercent: 50,
      scaleInCooldown: cdk.Duration.seconds(60),
      scaleOutCooldown: cdk.Duration.seconds(60),
    });

    new cdk.CfnOutput(this, 'VpcId', {
      value: vpc.vpcId,
    });
    new cdk.CfnOutput(this, 'DbEndpoint', {
      value: dbInstance.instanceEndpoint.socketAddress,
    });
    new cdk.CfnOutput(this, 'DbSecretName', {
      value: dbSecret.secretName,
    });
    new cdk.CfnOutput(this, 'CoinsTableName', {
      value: coinsTable.tableName,
    });
    new cdk.CfnOutput(this, 'MoodsTableName', {
      value: moodsTable.tableName,
    });
    new cdk.CfnOutput(this, 'MediaBucketName', {
      value: mediaBucket.bucketName,
    });
    new cdk.CfnOutput(this, 'BackendAlbDnsName', {
      value: loadBalancer.loadBalancerDnsName,
    });
    new cdk.CfnOutput(this, 'BackendRepositoryUri', {
      value: backendRepository.repositoryUri,
    });
    new cdk.CfnOutput(this, 'OpenAiSecretName', {
      value: openAiSecret.secretName,
    });
    new cdk.CfnOutput(this, 'JwtSecretName', {
      value: jwtSecret.secretName,
    });
    new cdk.CfnOutput(this, 'MapsApiSecretName', {
      value: mapsApiKeySecret.secretName,
    });
  }
}
