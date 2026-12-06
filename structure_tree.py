import os

buf = []

def gen_tree_buf(path, prefix="", exclude=(".git", "__pycache__", "venv")):
    entries = sorted(e for e in os.listdir(path) if e not in exclude)
    for idx, name in enumerate(entries):
        full = os.path.join(path, name)
        last = idx == len(entries) - 1
        connector = "└── " if last else "├── "
        buf.append(prefix + connector + name)
        if os.path.isdir(full):
            next_prefix = prefix + ("    " if last else "│   ")
            gen_tree_buf(full, next_prefix, exclude)

if __name__ == "__main__":
    target = "."
    buf.append(os.path.basename(target) + "/")
    gen_tree_buf(target)
    outPath = os.path.join(target, "structure.md")
    with open(outPath, "w", encoding="utf-8") as f:
        f.write("\n".join(buf))
