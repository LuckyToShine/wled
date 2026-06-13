#!/bin/bash
# wled automated installer for Arch Linux

# 1. Root Check
if [ "$EUID" -ne 0 ]; then
  echo "Error: This installer requires root privileges."
  echo "Please run with: sudo ./install_wled.sh"
  exit 1
fi

echo "Starting wled installation..."

# 2. Write the wled script to /usr/local/bin
cat << 'EOF' > /usr/local/bin/wled
#!/bin/bash
# wled - Wayland LED Enforcer (Automated)

if [ "$#" -ne 2 ]; then
    echo "Usage: wled [capslock|numlock|scrolllock] [on|off|toggle]"
    exit 1
fi

LED=$(echo "$1" | tr '[:upper:]' '[:lower:]')
ACTION=$2
LED_PATH=$(find /sys/class/leds -name "*::${LED}" | head -n 1)

if [ -z "$LED_PATH" ]; then
    echo "Error: LED not found in /sys/class/leds/"
    exit 1
fi

BRIGHTNESS_FILE="${LED_PATH}/brightness"

if [ ! -w "$BRIGHTNESS_FILE" ]; then
    echo "Error: Missing write permissions. Run with sudo."
    exit 1
fi

for pid in $(pgrep -f "wled $LED"); do
    if [ "$pid" != "$$" ]; then
        kill -9 "$pid" 2>/dev/null
    fi
done

read -r CURRENT < "$BRIGHTNESS_FILE"

if [ "$ACTION" == "on" ]; then
    TARGET=1
elif [ "$ACTION" == "off" ]; then
    TARGET=0
elif [ "$ACTION" == "toggle" ]; then
    if [ "$CURRENT" -eq 1 ]; then
        TARGET=0
    else
        TARGET=1
    fi
else
    echo "Error: Use 'on', 'off', or 'toggle'."
    exit 1
fi

while true; do
    read -r CURRENT < "$BRIGHTNESS_FILE"
    
    if [ "$CURRENT" -ne "$TARGET" ]; then
        echo "$TARGET" > "$BRIGHTNESS_FILE"
    fi
    
    read -t 0.05
done
EOF

# 3. Set executable permissions
chmod +x /usr/local/bin/wled
echo "✓ Created executable at /usr/local/bin/wled"

# 4. Create the sudoers drop-in rule for passwordless execution
# This targets the 'wheel' group, standard for Arch users with sudo access.
echo "%wheel ALL=(ALL) NOPASSWD: /usr/local/bin/wled" > /etc/sudoers.d/99-wled
chmod 0440 /etc/sudoers.d/99-wled
echo "✓ Added passwordless sudo bypass for the wheel group"

echo ""
echo "========================================="
echo "wled installation complete!"
echo "========================================="
echo "Add your preferred bindings to hyprland.conf on the new partition:"
echo "  bind = , Scroll_Lock, exec, sudo wled scrolllock toggle"
echo "  exec-once = sudo wled numlock on"
