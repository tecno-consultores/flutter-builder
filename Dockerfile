# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)

FROM ubuntu:26.04

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

ARG GRADLE_SHA256="b2e9488498a2495d12f499d55c9a16fc48b1961ef051d384e13276e333de9f9b"
ARG ANDROID_TOOLS_SHA256="c71a5ad028f8cd0ed744b0876beb0007f93d082a7ba3e215685bb2b6420da9d3"
ARG FLUTTER_AMD64_SHA256="42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468"

ENV DEBIAN_FRONTEND="noninteractive"
ENV JAVA_VERSION="21"
ENV JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
ENV TZ="America/Caracas"
ENV GRADLE_VERSION="9.9.4"
ENV GRADLE_HOME="/opt/gradle"
ENV GRADLE_USER_HOME="/root/.gradle"
ENV GRADLE_OPTS="-Xmx2048m -Dorg.gradle.jvmargs=-Xmx2048m -Dorg.gradle.daemon=false -Dorg.gradle.workers.max=2 -Dorg.gradle.caching=true"
ENV GRADLE_URL="https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip"
ENV ANDROID_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip"
ENV ANDROID_VERSION="36"
ENV ANDROID_BUILD_TOOLS_VERSION="36.0.0"
ENV ANDROID_NDK_VERSION="28.2.13676358"
ENV CMAKE_VERSION="3.22.1"
ENV ANDROID_ARCHITECTURE="x86_64"
ENV ANDROID_SDK_ROOT="/usr/local/android-sdk"
ENV ANDROID_HOME="/usr/local/android-sdk"
ENV FLUTTER_CHANNEL="stable"
ENV FLUTTER_VERSION="3.50.4"
ENV FLUTTER_ROOT="/opt/flutter"
ENV FLUTTER_URL="https://storage.googleapis.com/flutter_infra_release/releases/$FLUTTER_CHANNEL/linux/flutter_linux_$FLUTTER_VERSION-$FLUTTER_CHANNEL.tar.xz"
ENV PATH="$JAVA_HOME/bin:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/emulator:$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/platforms:$FLUTTER_ROOT/bin:$GRADLE_HOME/bin:$PATH"

WORKDIR /app

# dependencias
RUN rm -f /etc/dpkg/dpkg.cfg.d/excludes \
    && mkdir -p /usr/share/man/man1 \
    && apt-get update -qq \
    && apt-get -o Acquire::Retries=5 -y dist-upgrade \
    && apt-get -o Acquire::Retries=5 -y install --no-install-recommends --no-install-suggests \
        ca-certificates ruby-full rubygems build-essential awscli nano "openjdk-${JAVA_VERSION}-jdk" \
        aria2 pixz curl unzip sed git bash xz-utils libglvnd0 ssh xauth x11-xserver-utils \
        libpulse0 libxcomposite1 libgl1 \
    && apt-get clean \
    && apt-get -y autoremove --purge \
    && rm -rf /usr/bin/pebble /var/lib/pebble /var/lib/apt/lists/* /var/cache/apt/archives/* /tmp/* /usr/share/man/* /usr/share/doc/*

# fastlane
RUN gem install fastlane -NV

# gradle (SHA-256 verified)
RUN aria2c -x 16 -s 16 -k 1M --file-allocation=none --console-log-level=warn -d /app -o gradle.zip "$GRADLE_URL" \
    && printf '%s  %s\n' "${GRADLE_SHA256}" "/app/gradle.zip" | sha256sum -c - \
    && unzip -q /app/gradle.zip -d /app \
    && mv "/app/gradle-${GRADLE_VERSION}" "$GRADLE_HOME" \
    && rm -fv /app/gradle.zip \
    && mkdir -p "$GRADLE_USER_HOME" \
    && printf "org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8\norg.gradle.daemon=false\norg.gradle.workers.max=2\norg.gradle.caching=true\n" > "$GRADLE_USER_HOME/gradle.properties"

# android sdk (SHA-256 verified)
RUN mkdir -p /root/.android "$ANDROID_SDK_ROOT/cmdline-tools/latest" \
    && touch /root/.android/repositories.cfg \
    && aria2c -x 16 -s 16 -k 1M --file-allocation=none --console-log-level=warn -d /app -o android_tools.zip "$ANDROID_TOOLS_URL" \
    && printf '%s  %s\n' "${ANDROID_TOOLS_SHA256}" "/app/android_tools.zip" | sha256sum -c - \
    && unzip -qq -d /tmp/android-dl /app/android_tools.zip \
    && rm -fv /app/android_tools.zip \
    && mv /tmp/android-dl/cmdline-tools/* "$ANDROID_SDK_ROOT/cmdline-tools/latest/" \
    && rm -rf /tmp/android-dl \
    && (yes "y" || true) | sdkmanager --licenses >/dev/null \
    && (yes "y" || true) | sdkmanager \
        "platform-tools" \
        "build-tools;$ANDROID_BUILD_TOOLS_VERSION" \
        "platforms;android-$ANDROID_VERSION" \
        "ndk;$ANDROID_NDK_VERSION" \
        "cmake;$CMAKE_VERSION"

# flutter (SHA-256 verified) + Gradle wrapper warmup using Flutter's current template
RUN aria2c -x 16 -s 16 -k 1M --file-allocation=none --console-log-level=warn -d /app -o flutter.tar.xz "$FLUTTER_URL" \
    && printf '%s  %s\n' "${FLUTTER_AMD64_SHA256}" "/app/flutter.tar.xz" | sha256sum -c - \
    && mkdir -p "$FLUTTER_ROOT" \
    && tar -I pixz -xf /app/flutter.tar.xz -C /opt/ \
    && rm -fv /app/flutter.tar.xz \
    && git config --global --add safe.directory /opt/flutter \
    && flutter config --no-analytics --jdk-dir="$JAVA_HOME" \
    && TAR_OPTIONS="--no-same-owner" flutter precache --android \
    && flutter create /tmp/warmup \
    && (cd /tmp/warmup/android && ./gradlew help --no-daemon) \
    && rm -rf /tmp/warmup \
    && flutter doctor

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD flutter --version >/dev/null 2>&1 && java -version >/dev/null 2>&1 && gradle --version >/dev/null 2>&1 && adb version >/dev/null 2>&1 || exit 1

ARG BUILD_DATE=""
LABEL org.opencontainers.image.authors="Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)" \
      org.opencontainers.image.title="sinfallas/flutter-builder" \
      org.opencontainers.image.description="Android APK/AAB release builder with Ubuntu 26.04, OpenJDK 21, Gradle 9.9.4, Android SDK 36, Flutter 3.50.4 and Fastlane" \
      org.opencontainers.image.source="https://github.com/tecno-consultores/flutter-builder" \
      org.opencontainers.image.url="https://hub.docker.com/r/sinfallas/flutter-builder" \
      org.opencontainers.image.licenses="GPL-2.0-only" \
      org.opencontainers.image.version="${FLUTTER_VERSION}" \
      org.opencontainers.image.created="${BUILD_DATE}"

CMD ["/bin/bash"]
