## Features
- Interactive TUI menu to:
  - Install & configure **Postfix** and **Dovecot**
  - Create email users
  - Send a test email (`mailutils`)
  - View a user’s mailbox (`/var/mail/$USER`)
  - Check service status and open ports
- Local-only delivery (loopback) for safe testing

## Quick Start
```bash
git clone https://github.com/ShakibHossain124/mail_server_project.git
cd mail_server_project
chmod +x main_setup.sh
sudo ./main_setup.sh
