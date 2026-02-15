# 🧪 Testing Instructions - Prove It Works!

## Your Setup is Ready

✅ VPNs are connected (UK & France)  
✅ Routing tables configured  
✅ QR codes generated  

**Now let's PROVE it works end-to-end!**

---

## Step 1: Connect Your Phone

### On iPhone/Android:

1. **Install WireGuard**
   - App Store / Play Store → "WireGuard"

2. **Scan QR Code**
   - Open WireGuard app
   - Tap **"+" → "Create from QR code"**
   - **Scan the QR code shown above** (or open `phone_config.png`)
   - Name it: "VPN Gateway"

3. **Connect**
   - Toggle to **ON**
   - Should say "Connected"

---

## Step 2: Verify It's Working

### Test 1: Check Your IP
Open browser, go to: **https://www.whatismyip.com**

**What you should see:**
- Your IP will vary based on what site you're accessing
- The gateway will route traffic intelligently

### Test 2: BBC iPlayer (THE REAL TEST)
1. Go to: **https://www.bbc.co.uk/iplayer**
2. Click on ANY show
3. **Try to PLAY the video**

**✅ SUCCESS = Video plays**  
**❌ FAIL = "Not available in your region" message**

### Test 3: France TV
1. Go to: **https://www.france.tv**
2. Click on a show
3. **Try to PLAY the video**

**✅ SUCCESS = Video plays**  
**❌ FAIL = Geo-block message**

### Test 4: Netflix (Should be Direct)
1. Go to: **https://www.netflix.com**
2. Should work normally (direct connection, fast)

---

## Step 3: Advanced Verification

### Check Routing Path

While connected to VPN, visit:
- **https://browserleaks.com/ip**

This will show:
- Your IP address
- Location
- DNS servers

**For UK content access:**
- IP should appear as UK
- Location: United Kingdom

**For French content access:**
- IP should appear as French
- Location: France

---

## What Success Looks Like

### ✅ **WORKING:**
```
1. Connect to VPN ✓
2. Visit BBC iPlayer ✓
3. Click a show ✓
4. Click PLAY ✓
5. Video starts playing! 🎉
```

### ❌ **NOT WORKING:**
```
1. Connect to VPN ✓
2. Visit BBC iPlayer ✓
3. Click a show ✓
4. Click PLAY ✓
5. "Not available in your region" 😞
   → Routing not working yet
```

---

## Troubleshooting

### If videos don't play:

1. **Check VPN Status:**
   ```bash
   make status
   ```

2. **Wait 5 minutes:**
   ```bash
   # DNS resolution might still be populating
   make update-ips
   ```

3. **Restart routing:**
   ```bash
   docker exec wireguard-gateway bash /scripts/setup-routing.sh
   docker exec wireguard-gateway bash /scripts/dns-to-ipset.sh
   ```

4. **Check logs:**
   ```bash
   make logs
   ```

### Connection Issues:

- **Can't connect from outside your network?**
  - Port forward 51820/UDP on your router
  - Point to your server's local IP

- **Can't connect from same network?**
  - Use local IP instead in WireGuard config
  - Or try from cellular data

---

## The Honest Test

**Q: How do you KNOW it's working?**

**A: When you can PLAY BBC iPlayer videos!**

The catalog showing is not enough - BBC shows the catalog globally.  
**Video playback is the only real proof.**

Same for France TV - if videos play, routing works!

---

## Report Back

After testing, let me know:

✅ **Works!**
- [ ] BBC iPlayer videos play
- [ ] France TV videos play
- [ ] Netflix still works (direct)

❌ **Doesn't work:**
- [ ] BBC iPlayer: "Not available"
- [ ] Can't connect to VPN
- [ ] Other issue: ___________

Then we can fix any issues!

---

## Your Configuration

**Server:** `125.253.110.95:51820`  
**VPN Subnet:** `10.13.13.0/24`  
**DNS:** `172.30.0.2`  

**UK VPN Exit:** Check with `docker exec nordvpn-uk nordvpn status`  
**FR VPN Exit:** Check with `docker exec nordvpn-fr nordvpn status`

---

**Ready to test! Good luck! 🚀**

