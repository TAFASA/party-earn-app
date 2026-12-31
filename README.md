name: Build Flutter APK

on:
  push:
    branches: [ "main" ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: 'zulu'
          java-version: '17'

      - uses: subosito/flutter-action@v2
        with:
          channel: 'stable'

      - name: Create Android Project Files
        run: flutter create --org com.tafasa.partyearn --platforms=android .

      - name: Configure Firebase and SDK 37
        run: |
          if [ -f "google-services.json" ]; then
            mv google-services.json android/app/
          fi
          sed -i 's/compileSdk = flutter.compileSdkVersion/compileSdk = 37/g' android/app/build.gradle.kts
          sed -i 's/plugins {/plugins {\n    id("com.google.gms.google-services")/g' android/app/build.gradle.kts
          sed -i 's/id("com.android.application")/id("com.android.application")\n    id("com.google.gms.google-services") version "4.4.2" apply false/g' android/settings.gradle.kts

      - name: Get dependencies and Build APK
        run: |
          flutter pub get
          flutter build apk --release

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: party-earn-app-release
          path: build/app/outputs/flutter-apk/app-release.apk
