#!/bin/bash

# Check for root privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "Please run with sudo!"
    exit 1
fi

# Main menu function
show_menu() {
    clear
    echo "=============================="
    echo "  MAIL SERVER SETUP - OS COURSE"
    echo "=============================="
    echo "1. Install & Configure Server"
    echo "2. Create Email User"
    echo "3. Send Test Email"
    echo "4. Check User Mailbox"
    echo "5. View Server Status"
    echo "6. Exit"
    echo "=============================="
    read -p "Enter choice [1-6]: " choice
}

# Install function
install_server() {
    echo -e "\n[INSTALLING PACKAGES]"
    apt update
    apt install -y postfix dovecot-imapd dovecot-pop3d mailutils
    
    echo -e "\n[CONFIGURING POSTFIX]"
    postconf -e "myhostname = localhost"
    postconf -e "mydestination = localhost"
    postconf -e "inet_interfaces = loopback-only"
    postconf -e "mynetworks = 127.0.0.0/8"
    
    echo -e "\n[CONFIGURING DOVECOT]"
    sed -i 's/^#disable_plaintext_auth = yes/disable_plaintext_auth = no/' /etc/dovecot/conf.d/10-auth.conf
    sed -i 's/^auth_mechanisms = .*/auth_mechanisms = plain/' /etc/dovecot/conf.d/10-auth.conf
    sed -i 's|^mail_location = .*|mail_location = mbox:~/mail:INBOX=/var/mail/%u|' /etc/dovecot/conf.d/10-mail.conf
    
    echo -e "\n[RESTARTING SERVICES]"
    systemctl restart postfix dovecot
    echo -e "\nSERVER SETUP COMPLETE!"
    sleep 2
}

# User creation
create_user() {
    read -p "Enter username: " username
    if id "$username" &>/dev/null; then
        echo "User $username already exists!"
    else
        adduser --disabled-password --gecos "" "$username"
        echo "User $username created!"
    fi
    sleep 1
}

# Email sending
send_email() {
    read -p "Sender address: " sender
    read -p "Recipient address: " recipient
    read -p "Subject: " subject
    echo "Enter message (Ctrl+D to finish):"
    cat | mail -s "$subject" -r "$sender" "$recipient"
    echo "Email sent to $recipient!"
    sleep 1
}

# Mailbox checking
check_mailbox() {
    read -p "Username to check: " username
    mailbox="/var/mail/$username"
    
    if [ ! -f "$mailbox" ]; then
        echo "No mailbox found for $username!"
    elif [ ! -s "$mailbox" ]; then
        echo "Mailbox is empty!"
    else
        echo -e "\n=== MAILBOX CONTENTS ===\n"
        cat "$mailbox"
        echo -e "\n========================"
    fi
    read -p "Press [Enter] to continue"
}

# Service status check
server_status() {
    echo -e "\n[POSTFIX STATUS]"
    systemctl status postfix --no-pager | head -5
    
    echo -e "\n[DOVECOT STATUS]"
    systemctl status dovecot --no-pager | head -5
    
    echo -e "\n[OPEN PORTS]"
    ss -ltn | grep -E ':25|:110|:143'
    read -p "Press [Enter] to continue"
}

# Main program loop
while true; do
    show_menu
    case $choice in
        1) install_server ;;
        2) create_user ;;
        3) send_email ;;
        4) check_mailbox ;;
        5) server_status ;;
        6) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid option!"; sleep 1 ;;
    esac
done
