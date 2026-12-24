"""Puts scripts into one file that Studio can import, for changes too big to type in.
python3 tools/pack.py ~/Documents/scripts.rbxmx PuddleBoat PuddleLooks
In Studio: File > Import Roblox Model. You get a folder ScriptDelivery with the text of each script. Nothing in it runs.
Copy each text into the real script, compare the check numbers, then delete the folder and the file."""
import glob, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
if len(sys.argv) < 3:
    sys.exit(__doc__)
files = {os.path.basename(p).split('.')[0]: p for p in glob.glob(HERE + '/*.luau') + glob.glob(HERE + '/../src/**/*.luau', recursive=True)}
out = ['<roblox version="4"><Item class="Folder" referent="F"><Properties><string name="Name">ScriptDelivery</string></Properties>']
for name in sys.argv[2:]:
    if name not in files:
        sys.exit('there is no script called ' + name)
    text = open(files[name], encoding='utf-8', newline='').read()
    if ']]>' in text or '\r' in text:
        sys.exit(name + ' has a ]]> or Windows line ends in it, that would not arrive in one piece')
    out.append(f'<Item class="ModuleScript" referent="{name}"><Properties><string name="Name">{name}</string>'
               f'<ProtectedString name="Source"><![CDATA[{text}]]></ProtectedString></Properties></Item>')
out.append('</Item></roblox>')
open(sys.argv[1], 'w', encoding='utf-8', newline='').write(''.join(out))
print(len(sys.argv) - 2, 'scripts in', sys.argv[1])
