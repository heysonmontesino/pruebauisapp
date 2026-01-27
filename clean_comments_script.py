import os

target_dir = "uis-go-web-service-12nov"
extensions = [".py"]

print(f"Cleaning comments in {target_dir}...")

for root, dirs, files in os.walk(target_dir):
    # Skip node_modules and other ignored dirs to speed up and avoid processing wrong files
    if "node_modules" in dirs:
        dirs.remove("node_modules")
    if "src" in dirs:
        dirs.remove("src")
    if "public" in dirs:
        dirs.remove("public")
    if "__pycache__" in dirs:
        dirs.remove("__pycache__")
        
    for file in files:
        if any(file.endswith(ext) for ext in extensions):
            file_path = os.path.join(root, file)
            try:
                with open(file_path, "r", encoding="utf-8") as f:
                    lines = f.readlines()
                
                new_lines = []
                for line in lines:
                    stripped = line.strip()
                    # Remove lines that are strictly comments (start with #)
                    # Use a check to ensure we don't remove empty lines inside functions if needed, 
                    # but usually cleaning implies removing junk. 
                    # We keep empty lines for readability, but remove comment lines.
                    if stripped.startswith("#"):
                        continue
                    new_lines.append(line)
                
                # Write back only if changed
                if len(lines) != len(new_lines):
                    with open(file_path, "w", encoding="utf-8") as f:
                        f.writelines(new_lines)
                    print(f"Cleaned: {file_path}")
            except Exception as e:
                print(f"Error processing {file_path}: {e}")

print("Cleanup complete.")

