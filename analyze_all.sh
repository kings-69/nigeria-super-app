#!/bin/bash
set -e
echo "=== shared ==="
cd /home/kings/ridehailing/shared && flutter pub get -q && flutter analyze lib/ 2>&1
echo "=== customer_app ==="
cd /home/kings/ridehailing/customer_app && flutter pub get -q && flutter analyze lib/ 2>&1
echo "=== driver_app ==="
cd /home/kings/ridehailing/driver_app && flutter pub get -q && flutter analyze lib/ 2>&1
echo "=== admin_app ==="
cd /home/kings/ridehailing/admin_app && flutter pub get -q && flutter analyze lib/ 2>&1
echo "=== main_app ==="
cd /home/kings/ridehailing/main_app && flutter pub get -q && flutter analyze lib/ 2>&1
