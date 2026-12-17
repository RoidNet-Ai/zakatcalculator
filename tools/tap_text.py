#!/usr/bin/env python3
"""Tap the centre of a text element in a uiautomator dump."""
import re
import subprocess
import sys

xml = open(sys.argv[1]).read()
text = sys.argv[2]
m = re.search(
    r'text="' + re.escape(text) + r'"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',
    xml,
)
if not m:
    print(f"text not found: {text}")
    sys.exit(1)
cx = (int(m.group(1)) + int(m.group(3))) // 2
cy = (int(m.group(2)) + int(m.group(4))) // 2
print(f"tapping {text} at {cx},{cy}")
subprocess.run(["adb", "shell", "input", "tap", str(cx), str(cy)], check=True)
