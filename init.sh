mv /hy/hyserver.service /etc/systemd/system/hyserver.service

sudo systemctl daemon-reload

systemctl daemon-reload
systemctl enable hyserver.service
systemctl start hyserver.service
