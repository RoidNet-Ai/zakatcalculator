#!/usr/bin/env python3
"""Render the App Store search placement from this app's own captures."""
import os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.environ['STORE_SHEET_PATH'])
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sheet import measured
from sheet_config import CONFIG
measured.configure(ROOT, CONFIG)
measured.make_search()
