#!/usr/bin/env bash
# Compiles and runs SessionCipherTest with plain javac. Needs JDK 17+ and curl.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fetch() {
  for mirror in https://maven-central.storage-download.googleapis.com/maven2 https://repo1.maven.org/maven2; do
    curl -fsSL --retry 3 --retry-all-errors -o "$2" "$mirror/$1" && return 0
  done
  return 1
}

fetch junit/junit/4.13.2/junit-4.13.2.jar "$work/junit.jar"
fetch org/hamcrest/hamcrest-core/1.3/hamcrest-core-1.3.jar "$work/hamcrest.jar"

src=android/src/main/java/com/patodev/securesession
test=android/src/test/java/com/patodev/securesession
javac -d "$work/out" -cp "$work/junit.jar" "$src/SessionCipher.java" "$test/SessionCipherTest.java"
java -cp "$work/out:$work/junit.jar:$work/hamcrest.jar" org.junit.runner.JUnitCore com.patodev.securesession.SessionCipherTest
