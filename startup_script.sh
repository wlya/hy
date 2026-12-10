
#!/bin/bash

sudo apt update
sudo apt install -y git curl wget

# 参数 1：端口（已废弃，使用随机端口）
# 参数 2：原始密码（已废弃，使用随机密码）
PWD="${1:-wh0am1}"

SERVER_URL="vip.amazon.com"
# 1. 生成随机端口（40000-50000）和随机密码
SERVER_PORT=$(( $(date +%s) % 10001 + 40000 ))
# 2. 将随机密码计算为 SHA256 值作为 SERVER_KEY
SERVER_KEY=$(openssl rand -base64 12)

# 2. 获取 IPv4 和 IPv6 地址
VPS_IPV4=$(curl -s --ipv4 https://api.ipify.org/)
VPS_IPV6=$(curl -s --ipv6 http://v6.ipip.net/)

echo "VPS_IPV4: $VPS_IPV4"
echo "VPS_IPV6: $VPS_IPV6"

# 3. 通过 ipinfo.io 获取国家代码
VPS_COUNTRY=$(curl -s ipinfo.io | grep '"country"' | cut -d'"' -f4)
echo "VPS_COUNTRY: $VPS_COUNTRY"


# 检查目录是否存在，避免重复 clone 报错
if [ ! -d "/hy" ]; then
    sudo git clone https://github.com/wlya/hy /hy
fi

sudo chmod a+x /hy/*

# 写入配置文件
cat <<EOF | sudo tee /hy/config.yaml > /dev/null
listen: ${SERVER_PORT}

tls:
  cert: /hy/your_cert.crt
  key: /hy/your_key.key

auth:
  type: password
  password: ${SERVER_KEY}

masquerade:
  type: proxy
  proxy:
    url: ${SERVER_URL}
    rewriteHost: true
EOF

# 生成证书
TMP_CNF="/tmp/hy_san_$$.cnf"
cat > "$TMP_CNF" <<EOF
[req]
distinguished_name = req
[SAN]
subjectAltName = DNS:${SERVER_URL}
EOF

openssl req -x509 -newkey rsa:2048 -nodes -batch \
  -keyout /hy/your_key.key \
  -out /hy/your_cert.crt \
  -days 3650 \
  -subj "/CN=${SERVER_URL}" \
  -reqexts SAN \
  -extensions SAN \
  -config "$TMP_CNF"

rm -f "$TMP_CNF"

echo "ssconfig inited with Port: $SERVER_PORT"
echo "SERVER_KEY (SHA256): $SERVER_KEY"

bash /hy/init.sh

# 4. 将 IPv4 和 IPv6 分别作为两个服务器 POST 到 vip.val.run
# IPv4 服务器
curl --url 'https://vproxy.mali.eu.org/api/servers' \
  -H "X-API-Key: ${PWD}" \
  --data-raw "{\"name\":\"${VPS_COUNTRY}_6\",\"type\":\"hysteria2\",\"server\":\"${VPS_IPV4}\",\"port\":${SERVER_PORT},\"sni\":\"${SERVER_URL}\",\"password\":\"${SERVER_KEY}\",\"skip-cert-verify\":true,\"up\":\"80 Mbps\",\"down\":\"200 Mbps\",\"udp\":true}"

echo ""

# IPv6 服务器
curl --url 'https://vproxy.mali.eu.org/api/servers' \
  -H "X-API-Key: ${PWD}" \
  --data-raw "{\"name\":\"${VPS_COUNTRY}_6\",\"type\":\"hysteria2\",\"server\":\"${VPS_IPV6}\",\"port\":${SERVER_PORT},\"sni\":\"${SERVER_URL}\",\"password\":\"${SERVER_KEY}\",\"skip-cert-verify\":true,\"up\":\"80 Mbps\",\"down\":\"200 Mbps\",\"udp\":true}"