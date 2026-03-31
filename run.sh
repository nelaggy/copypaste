#!/bin/bash

PROJECT_NAME="copypaste"
SCHEME_NAME="copypaste"
BUILD_DIR="./build"

echo "--- Cleaning and Building ---"
ollama pull glm-ocr:latest

xcodebuild -scheme "$SCHEME_NAME" \
           -derivedDataPath "$BUILD_DIR"

if [ $? -eq 0 ]; then
    echo "--- Build Succeeded. Launching App... ---"
    
    APP_PATH="$BUILD_DIR/Build/Products/Debug/$PROJECT_NAME.app"
    
    open "$APP_PATH"
    
else
    echo "--- Build Failed ---"
    exit 1
fi

echo "--- Running post-build tasks ---"