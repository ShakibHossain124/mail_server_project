#!/bin/bash

# ===================================
# DIALOG-BASED MAIL SERVER MANAGEMENT
# ===================================

# Admin credentials
ADMIN_USER="admin"
ADMIN_PASS="1234"  # Change this for security

# Root check
if [ "$(id -u)" -ne 0 ]; then
    echo "Please run this script with sudo!"
    exit 1
fi

# =========================
# Admin Login
# =========================
login() {
    local username password
    username=$(dialog --stdout --inputbox "Enter admin username:" 8 40)
    password=$(dialog --stdout --insecure --passwordbox "Enter admin password:" 8 40)

    if [[ "$username" != "$ADMIN_USER" || "$password" != "$ADMIN_PASS" ]]; then
        dialog --msgbox "Invalid credentials! Exiting..." 6 40
        clear
        exit 1
    fi
}

# =========================
# Install Mail Server
# =========================
install_server() {
    dialog --infobox "Installing mail server..." 5 50
    sleep 1
    apt update
    apt install -y postfix dovecot-imapd dovecot-pop3d mailutils dialog sendmail

    # Configure postfix for local delivery to /var/mail
    postconf -e "myhostname = localhost"
    postconf -e "mydestination = localhost"
    postconf -e "inet_interfaces = loopback-only"
    postconf -e "mynetworks = 127.0.0.0/8"
    postconf -e "home_mailbox = "
    postconf -e "mailbox_command ="

    # Dovecot configuration
    sed -i 's/^#disable_plaintext_auth = yes/disable_plaintext_auth = no/' /etc/dovecot/conf.d/10-auth.conf
    sed -i 's/^auth_mechanisms = .*/auth_mechanisms = plain/' /etc/dovecot/conf.d/10-auth.conf
    sed -i 's|^mail_location = .*|mail_location = mbox:~/mail:INBOX=/var/mail/%u|' /etc/dovecot/conf.d/10-mail.conf

    systemctl restart postfix dovecot
    dialog --msgbox "Mail server installed!\nEmails will now go to /var/mail/username" 7 60
}

# =========================
# Create System User
# =========================
create_user() {
    local username password
    username=$(dialog --stdout --inputbox "Enter new username:" 8 40)
    if id "$username" &>/dev/null; then
        dialog --msgbox "User $username already exists!" 6 40
    else
        password=$(dialog --stdout --insecure --passwordbox "Enter password:" 8 40)
        adduser --gecos "" --disabled-password "$username"
        echo "$username:$password" | chpasswd
        dialog --msgbox "User $username created!" 6 50
    fi
}

# =========================
# List Users (UID >= 1000)
# =========================
list_users() {
    local users
    users=$(awk -F: '$3>=1000 && $3<65534 {print $1}' /etc/passwd)
    dialog --msgbox "System Users:\n$users" 20 60
}

# =========================
# Send Email (via sendmail)
# =========================
send_email() {
    local users from to subject body tmpfile menu_items

    users=$(awk -F: '$3>=1000 && $3<65534 {print $1}' /etc/passwd)
    menu_items=""
    for u in $users; do
        menu_items+="$u $u "
    done

    from=$(dialog --stdout --menu "Select Sender" 20 60 10 $menu_items)
    to=$(dialog --stdout --inputbox "Enter recipient username:" 8 40)
    subject=$(dialog --stdout --inputbox "Enter subject:" 8 50)

    # Multi-line body via temporary file
    tmpfile=$(mktemp)
    dialog --editbox "$tmpfile" 15 60 2>"$tmpfile"
    body=$(cat "$tmpfile")
    rm -f "$tmpfile"

    # Sendmail command to deliver to /var/mail/username
    sudo -u "$from" /usr/sbin/sendmail "$to" <<EOF
From: $from
To: $to
Subject: $subject

$body
EOF

    dialog --msgbox "Email sent from $from to $to!\nDelivered to /var/mail/$to" 7 60
}

# =========================
# Check Inbox
# =========================
check_inbox() {
    local username mailbox
    username=$(dialog --stdout --inputbox "Enter username to check inbox:" 8 40)
    mailbox="/var/mail/$username"

    if [ ! -f "$mailbox" ] || [ ! -s "$mailbox" ]; then
        dialog --msgbox "Inbox is empty!" 6 40
    else
        dialog --textbox "$mailbox" 20 80
    fi
}

# =========================
# Server Status
# =========================
server_status() {
    local postfix_status dovecot_status queue
    postfix_status=$(systemctl is-active postfix)
    dovecot_status=$(systemctl is-active dovecot)
    queue=$(mailq | head -20)
    dialog --msgbox "Postfix: $postfix_status\nDovecot: $dovecot_status\nMail Queue (Top 20):\n$queue" 20 80
}

# =========================
# Main Menu
# =========================
main_menu() {
    while true; do
        choice=$(dialog --stdout --menu "MAIL SERVER MENU" 20 60 8 \
            1 "Install & Configure Server" \
            2 "Create Email User" \
            3 "Send Email" \
            4 "Check User Mailbox" \
            5 "Server Status" \
            6 "List Users" \
            7 "Exit")

        case $choice in
            1) install_server ;;
            2) create_user ;;
            3) send_email ;;
            4) check_inbox ;;
            5) server_status ;;
            6) list_users ;;
            7) clear; exit 0 ;;
            *) dialog --msgbox "Invalid choice!" 6 40 ;;
        esac
    done
}

# =========================
# Run Script
# =========================
login
main_menu

