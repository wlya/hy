sudo mv /hy/hyserver.service /etc/systemd/system/hyserver.service

sudo systemctl daemon-reload

sudo systemctl enable hyserver.service
sudo systemctl stop hyserver.service
sudo systemctl start hyserver.service
