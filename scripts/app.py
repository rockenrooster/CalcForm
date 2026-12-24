"""What the scripts that look at the running development build have in common: adb, the remote control (dev/DevReceiver.kt), pictures."""
import glob, io, os, re, subprocess, sys, time
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADB = os.path.join(os.environ['LOCALAPPDATA'], 'Android', 'Sdk', 'platform-tools', 'adb.exe')
APP = 'dev.calcform.calc.debug'
class App:
    def __init__(self, serial='emulator-5592'):
        self.serial = serial
        if APP not in self.sh("dumpsys activity activities | grep ResumedActivity"): sys.exit('stopped: CalcForm is not in front on this device')
    def adb(self, *c): return subprocess.run([ADB, '-s', self.serial, *c], capture_output=True).stdout
    def sh(self, c): return self.adb('shell', c).decode(errors='replace').replace('\r', '')
    def do(self, c): self.sh("am broadcast -n %s/dev.calcform.calc.dev.DevReceiver --es do '%s'" % (APP, c))
    def shot(self): return Image.open(io.BytesIO(self.adb('exec-out', 'screencap', '-p'))).convert('RGB')
    def now(self): return self.sh("date '+%m-%d %H:%M:%S.000'").strip()
    def log(self, since, *tags): return self.sh("logcat -d -T '%s' -s %s" % (since, ' '.join(t + ':I' for t in tags)))
    def ask(self, command, pattern):
        """Sends a command that answers in the log and returns what matches."""
        since = self.now(); self.do(command)
        for _ in range(20):
            time.sleep(0.15); m = re.findall(pattern, self.log(since, 'CalcForm'))
            if m: return m[-1]
        return None
    def say(self): return self.ask('say', r'says (.*)')
    def where(self):
        """Where the keys and the number are now: name -> (left, top, right, bottom), px."""
        return {k: tuple(float(x) for x in b.split(',')) for k, b in re.findall(r'(\w+)=([\d.,-]+)', self.ask('where', r'(where .*)') or '')}
    def style(self, name, settle=0.6):
        """Puts the calculator into a style and waits until it is there."""
        self.do('style %s' % name)
        for _ in range(60):
            since = self.now(); self.do('shown'); time.sleep(0.25)
            if re.findall(r'shown (\w+)', self.log(since, 'CalcForm'))[-1:] == [name.upper()]: time.sleep(settle); return
        print('%s does not appear' % name, file=sys.stderr)
def styles(given): return [s.lower() for s in given] or [os.path.splitext(os.path.basename(p))[0] for p in sorted(glob.glob(os.path.join(ROOT, 'app/src/main/assets/shaders/styles/*.glsl')))]
