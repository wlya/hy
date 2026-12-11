sudo cp -f /hy/hyserver.service /etc/systemd/system/hyserver.service
sudo cp -f /ss/ssserver.service /etc/systemd/system/ssserver.service

sudo systemctl daemon-reload

sudo systemctl enable ssserver.service
sudo systemctl enable hyserver.service

sudo systemctl stop hyserver.service
sudo systemctl start ssserver.service

sudo systemctl stop hyserver.service
sudo systemctl start hyserver.service
