mv /hy/hyserver.service /etc/systemd/system/hyserver.service

systemctl daemon-reload

systemctl daemon-reload
systemctl enable hyserver.service
systemctl start hyserver.service
