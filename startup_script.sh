#!/usr/bin/env bash
set -e

sudo apt update
sudo apt install -y git curl wget

# 参数 1：端口（已废弃，使用随机端口）
# 参数 2：原始密码（已废弃，使用随机密码）
PWD="${1:-wh0am1}"

SERVER_URL="vip.amazon.com"
# 1. 生成随机端口（40000-50000）和随机密码
HY_PORT=$(( $(date +%s) % 10001 + 40000 ))
SS_PORT=$(( HY_PORT + 1 ))
echo "hyport: ${HY_PORT}, SS_PORT: ${SS_PORT}" 

BASE_KEY=$(openssl rand -base64 12)
SS_KEY=$(printf "%s" "$BASE_KEY" | openssl dgst -sha256 -binary | base64)

# 2. 获取 IPv4 和 IPv6 地址
VPS_IPV4=$(curl -s --ipv4 --max-time 5 https://api.ipify.org/ || true)
VPS_IPV6=$(curl -s --ipv6 --max-time 5 http://v6.ipip.net/ || true)

echo "VPS_IPV4: $VPS_IPV4"
echo "VPS_IPV6: $VPS_IPV6"

# 3. 通过 ipinfo.io 获取国家代码
VPS_COUNTRY=$(curl -s --max-time 5 ipinfo.io | grep '"country"' | cut -d'"' -f4 || true)
VPS_COUNTRY="${VPS_COUNTRY:-UN}"
echo "VPS_COUNTRY: $VPS_COUNTRY"

sudo rm -rf /hy
sudo git clone https://github.com/wlya/hy /hy

# 写入HY2配置文件（注意 listen 带冒号，masquerade url 带 https://）
cat <<EOF | sudo tee /hy/config.yaml > /dev/null
listen: :${HY_PORT}

tls:
  cert: /hy/your_cert.crt
  key: /hy/your_key.key

auth:
  type: password
  password: ${BASE_KEY}

masquerade:
  type: proxy
  proxy:
    url: https://${SERVER_URL}/
    rewriteHost: true
EOF

# 写入SS配置文件，使用上面定义的变量
echo "{\"server\":\"::\",\"server_port\":$SS_PORT,\"local_address\":\"127.0.0.1\",\"local_port\":1080,\"password\":\"$SS_KEY\",\"timeout\":600,\"method\":\"2022-blake3-chacha20-poly1305\"}" | sudo tee /ss/ssconfig.json > /dev/null

# 生成证书
TMP_CNF="/tmp/hy_san_$$.cnf"
cat > "$TMP_CNF" <<EOF
[req]
distinguished_name = req
[SAN]
subjectAltName = DNS:${SERVER_URL}
EOF

sudo openssl req -x509 -newkey rsa:2048 -nodes -batch \
  -keyout /hy/your_key.key \
  -out /hy/your_cert.crt \
  -days 3650 \
  -subj "/CN=${SERVER_URL}" \
  -reqexts SAN \
  -extensions SAN \
  -config "$TMP_CNF"

rm -f "$TMP_CNF"

# 修改权限可读
sudo chmod 755 /hy/*

echo "Inited: Hy2 $HY_PORT, SS $SS_PORT"
echo "        BASE_KEY: $BASE_KEY, SS_KEY: $SS_KEY"

if [ -f "/hy/init.sh" ]; then
    sudo bash /hy/init.sh
fi




# 4. 将 IPv4 和 IPv6 分别作为两个服务器 POST 到 vip.val.run
# IPv4 服务器
curl --url 'https://vproxy.mali.eu.org/api/servers' \
  -H "X-API-Key: ${PWD}" \
  --data-raw "{\"name\":\"${VPS_COUNTRY}_4_SS\",\"type\":\"ss\",\"server\":\"${VPS_IPV4}\",\"port\":${SS_PORT},\"cipher\":\"2022-blake3-chacha20-poly1305\",\"password\":\"${SS_KEY}\",\"udp\":true}"

echo ""

# IPv6 服务器
curl --url 'https://vproxy.mali.eu.org/api/servers' \
  -H "X-API-Key: ${PWD}" \
  --data-raw "{\"name\":\"${VPS_COUNTRY}_6_SS\",\"type\":\"ss\",\"server\":\"${VPS_IPV6}\",\"port\":${SS_PORT},\"cipher\":\"2022-blake3-chacha20-poly1305\",\"password\":\"${SS_KEY}\",\"udp\":true}"



# 4. 上报 IPv4 和 IPv6 服务器
if [ -n "$VPS_IPV4" ]; then
    curl -s --url 'https://vproxy.mali.eu.org/api/servers' \
      -H "X-API-Key: ${PWD}" \
      -H "Content-Type: application/json" \
      --data-raw "{\"name\":\"${VPS_COUNTRY}_4_HY2\",\"type\":\"hysteria2\",\"server\":\"${VPS_IPV4}\",\"port\":${HY_PORT},\"sni\":\"${SERVER_URL}\",\"password\":\"${BASE_KEY}\",\"skip-cert-verify\":true,\"up\":\"80 Mbps\",\"down\":\"200 Mbps\",\"udp\":true}"
    echo ""
fi

if [ -n "$VPS_IPV6" ]; then
    curl -s --url 'https://vproxy.mali.eu.org/api/servers' \
      -H "X-API-Key: ${PWD}" \
      -H "Content-Type: application/json" \
      --data-raw "{\"name\":\"${VPS_COUNTRY}_6_HY2\",\"type\":\"hysteria2\",\"server\":\"${VPS_IPV6}\",\"port\":${HY_PORT},\"sni\":\"${SERVER_URL}\",\"password\":\"${BASE_KEY}\",\"skip-cert-verify\":true,\"up\":\"80 Mbps\",\"down\":\"200 Mbps\",\"udp\":true}"
    echo ""
fi

