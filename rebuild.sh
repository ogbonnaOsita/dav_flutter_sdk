#!/bin/bash

# Clean and rebuild the plugin and fintech_app
echo "🧹 Cleaning build artifacts..."
cd fintech_app
flutter clean

echo "📦 Getting dependencies..."
flutter pub get

echo "🏗️ Building Android app..."
flutter build apk --debug

echo "✅ Build complete! Check logs above for any errors."
echo ""
echo "To install and test:"
echo "  flutter install"
echo ""
echo "To view logs:"
echo "  flutter logs"
