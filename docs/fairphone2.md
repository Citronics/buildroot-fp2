# Fairphone 2

The Fairphone 2 runs these images on the Lime carrier board (`fairphone2_lime_defconfig`) or as a phone (`fairphone2_defconfig`); it also powers the Lemon board. Both images boot the phone and the Lime carrier: U-Boot chooses the device tree at each boot ([bootloader](./bootloader.md)); the Lime image adds the Limeboard's packages. The Limeboard header and Home Assistant sections apply to the Lime image only.

| Feature              | Description                                                       |
| -------------------- | ----------------------------------------------------------------- |
| CPU                  | 4x2.26 Ghz Qualcomm Snapdragon 801 (ARMv7); capped at 1574 MHz without a battery ([power budget](#cpu-power-budget-without-a-battery)) |
| GPU                  | Qualcomm Adreno 330 GPU @ 578 Mhz                                 |
| Memory               | 2 GB LPDDR3 RAM                                                   |
| Storage              | eMMC ~20 GB on userdata partition                                 |
| Linux kernel         | 6.12.y linux-msm8x74 mainline fork (`6.12/release`)               |
| Console              | Serial `ttyMSM0` 115200 login, SSH; the phone image shows the kernel console on the display (no login) |
| GPIO, I2C, SPI       | Phone: none external. Lime: the [header](#limeboard-header-gpio-i2c-spi-adc-uart) |
| ADC                  | Lime: 8 header pins (10-bit)                                      |
| PWM                  | No                                                                |
| UART                 | [See UART](#uart)                                                 |
| Display              | 5" IPS LCD 1080x1920px HD 446 ppi                                 |
| Camera               | Yes but not supported                                             |
| Ethernet             | Phone: no. Lime: the carrier's Ethernet port (USB, DHCP) in Default mode |
| WiFi                 | Yes                                                               |
| Bluetooth            | Yes (BlueZ) [See Bluetooth](#bluetooth)                           |
| Audio                | Yes but not supported                                             |
| Modem                | Yes 2G/3G/LTE dual SIM, mobile data [See Modem](#modem)           |

## WiFi devices

The base image includes firmware and drivers for the wcn36xx wifi device onboard.

1. Make sure you can access your FP2 via ssh or UART
2. Use `nmcli --ask dev wifi connect <YOURSSID>`

## UART

The serial console is `ttyMSM0`, 115200 8N1. On the Lime carrier it is on the FP2 UART header ([wiki](https://wiki.citronics.eu/w/index.php?title=UART)). On the phone it requires disassembling the phone and soldering wires on the motherboard: see this [discussion thread](https://forum.fairphone.com/t/information-about-the-debug-connector-on-the-fp2/23746/2).

## Bluetooth

Bluetooth is supported through the BlueZ stack: dbus and bluetoothd start at boot; use `bluetoothctl`.

## Modem

The modem is a QMI device driven by ModemManager. udev, rmtfs, ModemManager and the modem-setup scripts start at boot; the modem appears about 35 s after boot (`mmcli -L`). Mobile data:

1. Make sure you can access your FP2 via ssh or UART
2. Use `nmcli connection add type gsm ifname '*' con-name gsm apn <YOUR APN> gsm.initial-eps-bearer-apn <YOUR APN>` (the APN the modem attaches to LTE with: left at another operator's, LTE fails or the phone stays on 2G)
3. Then type `nmcli connection up gsm`

## Limeboard header (GPIO, I2C, SPI, ADC, UART)

With the [Limeboard I/O firmware](https://github.com/Citronics/limeboard-firmware) on its STM32, the Limeboard's Raspberry Pi style header shows up as standard Linux devices through the kernel's `citronics-dln2` driver, with the Pi's BCM numbering:

| Linux device | Header |
|---|---|
| GPIO chip `citronics-dln2`, lines 0-27 | GPIO0 to GPIO27 (lines 28-31: RGB LED red, green, blue, user button) |
| I2C buses `citronics-dln2-i2c-…-0` and `-1` | i2c1: SDA GPIO2, SCL GPIO3; i2c0: SDA GPIO0, SCL GPIO1 |
| `/dev/spidev0.*`, `/dev/spidev1.*` | SPI0: MOSI GPIO10, MISO GPIO9, SCLK GPIO11, CE0 GPIO8, CE1 GPIO7; SPI1: MOSI GPIO20, MISO GPIO19, SCLK GPIO21, CE0-2 GPIO18/17/16 |
| IIO ADC `citronics-dln2-adc` (10-bit, 3.3 V) | GPIO5, 12, 16, 22, 17, 25, 20, 23 |
| `/dev/serial0`, the USB serial port `/dev/ttyACM*` | UART TXD GPIO14, RXD GPIO15 |

Use them with the usual tools: `/sys/class/gpio` or Python (gpiozero, lgpio, RPi.GPIO), `i2cdetect -y -r <bus>`, `i2cget`, the IIO files under `/sys/bus/iio/devices/`. A pin is plain GPIO until a function uses it. The driver binds to the firmware's USB ID by itself; the `limeboard-io` package names the UART `/dev/serial0` (udev rule) and installs `dfu-util`.

As on a Raspberry Pi, the I2C and SPI buses are off until `/etc/limeboard/config.txt` turns them on, with the same lines (`dtparam=i2c_arm=on`, `dtparam=spi=on`, `dtoverlay=spi1-3cs`, `dtoverlay=i2c0`); `limeboard-config enable i2c1` adds a line and applies it at once.

Raspberry Pi gpiozero code runs unchanged with `GPIOZERO_PIN_FACTORY=limeboard`: the `limeboard` pin factory is gpiozero's lgpio factory on the `citronics-dln2` chip, and names the onboard LED and button `LED_R`, `LED_G`, `LED_B` and `BUTTON`. Use `LED` and `RGBLED(..., pwm=False)`: the firmware has no PWM. RPi.GPIO (rpi-lgpio) and Adafruit Blinka work as well: at Python startup, `limeboard_compat` selects the `limeboard` factory, points RPi.GPIO at the `dln2` chip and gives Blinka the Limeboard's `board` module (Blinka itself is installed with pip: `python3 -m ensurepip`, then `pip3 install adafruit-blinka`). `LIMEBOARD_COMPAT=0` turns it off.

To update the firmware to the version the image carries: `limeboard-config firmware update`. `limeboard-config` is also the Limeboard's `raspi-config`: it turns the buses and a login console on `/dev/serial0` on and off, and a `raspi-config` command answers HAT installers' `raspi-config nonint` calls through it.

By hand: `dfu-util -e` reboots the STM32 into its ROM bootloader (also reached by holding the user button at power-on), then `dfu-util -d 0483:df11 -a 0 -s 0x08000000:leave -D /usr/share/limeboard/limeboard-io.bin`. Back up the whole flash first with `dfu-util -d 0483:df11 -a 0 -s 0x08000000:524288:leave -U backup.bin`.

## Home Assistant

`limeboard-ha` (one Python script on paho-mqtt, psutil and gpiozero) makes the Limeboard a Home Assistant device through MQTT discovery: the phone's temperature, CPU frequency, load, memory, supply voltage, uptime and address, its accelerometer (with a tilt angle), gyroscope, magnetometer, and light and proximity sensors when present (every second), a reboot button, and the board's RGB LED (8 colours) and user button.

1. In Home Assistant: install the Mosquitto broker add-on, add the MQTT integration, and create a user for the board (`homeassistant` is reserved by the add-on).
2. On the board: `limeboard-config ha setup` asks for the broker, user and password and turns the agent on (it is off until then). By hand: set `MQTT_HOST`, `MQTT_USER` and `MQTT_PASSWORD` in `/etc/limeboard-ha.conf`, then `limeboard-config ha enable`.

The board appears under Settings > Devices & services > MQTT. Entities, MQTT topics and design: the [limeboard-ha README](https://github.com/Citronics/limeboard-extras/blob/v1.0.6/limeboard-ha/README.md).

## CPU power budget without a battery

The Lime carrier has no battery to absorb current peaks, nor does a phone whose battery is removed: without a battery the images limit the CPUs to what the weakest supply carries (3.31 W, 1574 MHz), through the kernel's powercap DTPM zone; with one the CPUs are not limited. U-Boot reports the battery on the kernel command line (`citronics.battery=`); with an older U-Boot the kernel's battery supply decides, and it reports a removed battery as present. `limeboard-config cpu-budget LEVEL` (`default`, `medium`, `high` or `yolo`, no limit) changes it now and at boot; `CPU_BUDGET_UW` in `/etc/default/citronics-power-budget` sets it in microwatts.

## GPS

The Qualcomm modem includes a GPS receiver. The `gps-assist` package handles downloading and injecting XTRA predicted orbit data to reduce time-to-first-fix (TTFF).

### How it works

On Android, Qualcomm's GPS HAL automatically injects assistance data (XTRA predicted orbits, reference time, approximate position) into the modem at every GPS session start. Without this, the modem performs a cold start which can take several minutes or fail entirely.

The `gps-assist` service replicates this on buildroot:

- **At boot**: downloads XTRA data from Qualcomm's servers and injects it into the modem via ModemManager
- **When the network comes up**, and **every 12 hours** (cron): XTRA data is refreshed (valid for ~7 days, downloaded again after 3 days)
- **Cache**: `/var/cache/gps/xtra.bin`, in RAM: it is downloaded again after each reboot

XTRA data is stored in modem RAM only (not persisted in the modem's EFS). It must be re-injected after every reboot.

### Usage

```sh
# Check GPS and XTRA status
gps-assist status

# Manually trigger XTRA download and injection
gps-assist inject

# Refresh XTRA data (re-downloads if stale)
gps-assist refresh
```

### Reading GPS data

```sh
# Enable GPS and get NMEA output via ModemManager
mmcli -m any --location-enable-gps-raw --location-enable-gps-nmea
mmcli -m any --location-get
```

### Using GPS without a SIM card

GPS works independently of the cellular network — no SIM card is required to acquire a satellite fix. However there are two caveats when running without a SIM:

1. **Internet for XTRA download**: the phone needs internet connectivity to download XTRA assistance data. Without a SIM, connect to WiFi first:
   ```sh
   nmcli --ask dev wifi connect <YOURSSID>
   ```

2. **XTRA injection limitation**: on MSM8974 firmware, ModemManager reports the modem as `failed` (reason: `sim-missing`) when no SIM is inserted. In this state, XTRA data injection via `mmcli --location-inject-assistance-data` times out due to the QMI LOC service not responding. GPS will still work, but without XTRA it performs a cold start (slower TTFF). The `gps-assist` service detects this and skips XTRA injection gracefully.

3. **Enabling GPS still works**: despite the modem being in `failed` state, enabling GPS location sources works fine:
   ```sh
   mmcli -m any --location-enable-gps-raw --location-enable-gps-nmea
   mmcli -m any --location-get
   ```

### Troubleshooting

- **GPS never locks**: make sure the phone has a clear view of the sky. Indoor GPS reception is very weak on the FP2. Try near a window or outside.
- **XTRA injection fails**: check `cat /var/log/gps-assist.log` for details. If the modem is in `failed` state (no SIM), XTRA injection is expected to fail.
- **No NMEA output**: verify that the modem is detected with `mmcli -L` and that GPS is enabled with `mmcli -m any --location-status`.
