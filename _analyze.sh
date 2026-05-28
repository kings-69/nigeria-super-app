#!/bin/bash
for app in shared customer_app driver_app admin_app main_app; do
  echo "=== $app ==="
  cd /home/kings/ridehailing/$app && flutter analyze lib/ 2>&1
done
