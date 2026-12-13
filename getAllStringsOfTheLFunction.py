import re
import os

BLACKLIST = {
    "bundle_compile.lua",
}

def scan_l_strings(root_dir):
    pattern = re.compile(r'\bL\s*\(\s*["\'](.*?)["\']\s*\)')
    collected = set()

    for dirpath, _, filenames in os.walk(root_dir):
        for name in filenames:
            if name in BLACKLIST:
                print("skip:", os.path.join(dirpath, name))
                continue
            if name.lower().endswith(".lua"):
                full_path = os.path.join(dirpath, name)
                try:
                    with open(full_path, "r", encoding="utf-8") as f:
                        for line in f:
                            matches = pattern.findall(line)
                            for m in matches:
                                collected.add(m)
                except Exception:
                    pass

    result = '''
return {\n'''
    for s in sorted(collected):
        escaped = s.replace('"', '\\"')
        result += f'    ["{escaped}"] = "{escaped}",\n'
    result += "}"
    return result

if __name__ == "__main__":
    py_dir = os.path.dirname(os.path.abspath(__file__))
    project_root = py_dir
    output_file = os.path.join(py_dir, "en_us.lua")
    content = scan_l_strings(project_root)
    with open(output_file, "w", encoding="utf-8") as fw:
        fw.write(content)
    print("已写入：", output_file)