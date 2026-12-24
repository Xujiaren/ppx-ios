import sys, glob, os
from tree_sitter import Language, Parser
import tree_sitter_swift as tss
lang = Language(tss.language())
parser = Parser(lang)
root = r"D:\project\ppx\shu-chong-life-mobile-version\ios\PinPinWash"
files = sorted(glob.glob(os.path.join(root, "**", "*.swift"), recursive=True))
bad = 0
for f in files:
    src = open(f, "rb").read()
    tree = parser.parse(src)
    errs = []
    stack = [tree.root_node]
    while stack:
        n = stack.pop()
        if n.type == "ERROR" or n.is_missing:
            errs.append((n.start_point[0] + 1, n.type, n.start_point[1], src[n.start_byte:min(n.end_byte, n.start_byte + 80)].decode("utf-8", "replace").replace("\n", " ")))
        for c in n.children:
            stack.append(c)
    if errs:
        bad += 1
        print(f"== {os.path.relpath(f, root)}  ({len(errs)} issues)")
        for ln, typ, col, txt in sorted(errs)[:6]:
            print(f"   L{ln}:{col} {typ}: {txt}")
print(f"checked {len(files)} files, files with syntax errors: {bad}")
