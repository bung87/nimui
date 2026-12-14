#!/bin/bash
# Build the browser demos and run the DOM-backend browser tests.
# Prereqs: nim on PATH; `npm i puppeteer-core @sparticuz/chromium esbuild` (set NODE_PATH to that node_modules).
set -e
node -e "require('puppeteer-core'); require('@sparticuz/chromium')" 2>/dev/null || { echo "puppeteer-core/@sparticuz/chromium not found: npm i puppeteer-core @sparticuz/chromium esbuild, then export NODE_PATH=<that node_modules>"; exit 2; }
cd "$(dirname "$0")/../.."
for app in js_demo js_dialogs js_canvas; do tools/js/build.sh tools/$app.nim web >/dev/null; done
printf '<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;height:100%%}</style></head><body><script src="%s"></script></body></html>' js_dialogs.min.js > web/dialogs.html
printf '<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;height:100%%}</style></head><body><script src="%s"></script></body></html>' js_canvas.min.js > web/canvas.html
node tools/js/run_tests.js web
