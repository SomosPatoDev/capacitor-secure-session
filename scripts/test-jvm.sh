#!/usr/bin/env bash
# Compiles and runs SessionCipherTest with plain javac. Needs JDK 17+ and curl.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

curl -fsSL --retry 5 --retry-all-errors -o "$work/junit.jar" https://repo1.maven.org/maven2/junit/junit/4.13.2/junit-4.13.2.jar
curl -fsSL --retry 5 --retry-all-errors -o "$work/hamcrest.jar" https://repo1.maven.org/maven2/org/hamcrest/hamcrest-core/1.3/hamcrest-core-1.3.jar

src=android/src/main/java/com/patodev/securesession
test=android/src/test/java/com/patodev/securesession
javac -d "$work/out" -cp "$work/junit.jar" "$src/SessionCipher.java" "$test/SessionCipherTest.java"
java -cp "$work/out:$work/junit.jar:$work/hamcrest.jar" org.junit.runner.JUnitCore com.patodev.securesession.SessionCipherTest
