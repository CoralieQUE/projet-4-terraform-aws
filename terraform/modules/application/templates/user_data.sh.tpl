#!/bin/bash
set -euo pipefail

dnf update -y
dnf install -y nginx

cat <<EOF > /usr/share/nginx/html/index.html
<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="UTF-8">
  <title>${project} - ${env}</title>
</head>
<body>
  <h1>${project} - ${env}</h1>
</body>
</html>
EOF

systemctl enable --now nginx