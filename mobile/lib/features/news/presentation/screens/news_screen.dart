import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../common/presentation/widgets/app_back_button.dart';
import '../../domain/news_article.dart';
import '../controllers/news_controller.dart';

class NewsScreen extends ConsumerWidget {
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newsAsync = ref.watch(newsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('UIS Hoy'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed:
                () => ref.read(newsControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: newsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => _NewsError(
              message: error.toString(),
              onRetry:
                  () => ref.read(newsControllerProvider.notifier).refresh(),
            ),
        data:
            (articles) => RefreshIndicator(
              onRefresh:
                  () => ref.read(newsControllerProvider.notifier).refresh(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: articles.length,
                itemBuilder: (_, index) {
                  final item = articles[index];
                  final meta = _buildMeta(item);
                  final previewImage =
                      item.thumbnailUrl ?? item.imageUrl ?? item.heroImageUrl;
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: InkWell(
                      onTap: () => _showNewsDetail(context, item),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            if (previewImage != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  previewImage,
                                  width: 72,
                                  height: 72,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color:
                                      Theme.of(
                                        context,
                                      ).colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.article),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    meta,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
      ),
    );
  }

  String _buildMeta(NewsArticle article) {
    final date = article.publishAt ?? article.createdAt;
    final formatted = DateFormat.yMMMMd('es').format(date);
    final tag = article.tag ?? article.category;
    return '$tag • $formatted';
  }

  void _showNewsDetail(BuildContext context, NewsArticle article) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NewsDetailSheet(article: article),
    );
  }
}

class _NewsError extends StatelessWidget {
  const _NewsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}

class _NewsDetailSheet extends StatelessWidget {
  const _NewsDetailSheet({required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat.yMMMMEEEEd('es').add_Hm();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder:
          (context, controller) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListView(
              controller: controller,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                if (article.heroImageUrl != null ||
                    article.imageUrl != null ||
                    article.thumbnailUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      article.heroImageUrl ??
                          article.imageUrl ??
                          article.thumbnailUrl!,
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  article.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (article.subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(article.subtitle!, style: theme.textTheme.titleMedium),
                ],
                const SizedBox(height: 12),
                Text(
                  dateFormat.format(article.publishAt ?? article.createdAt),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Text(article.body, style: theme.textTheme.bodyLarge),
                if (article.ctaUrl != null) ...[
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _launch(article.ctaUrl!),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Ver más'),
                  ),
                ],
              ],
            ),
          ),
    );
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
