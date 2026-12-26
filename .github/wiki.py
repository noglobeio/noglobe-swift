# wiki.py DIR: docs/wiki as pages of the GitHub wiki, into DIR
import glob, os, re, shutil, sys
to, repo = sys.argv[1], 'https://github.com/' + os.environ['GITHUB_REPOSITORY']
name = {'js': 'JavaScript', 'python': 'Python', 'go': 'Go', 'rust': 'Rust', 'java': 'Java', 'csharp': 'C#', 'php': 'PHP', 'ruby': 'Ruby', 'swift': 'Swift'}
lang = repo.rsplit('-', 1)[1]
order = ['Getting-started', 'Send-a-file-to-a-customer', 'Files', 'Links', 'Administration', 'Errors-and-retries', 'Configuration', 'Upgrading-from-0.4']
for old in glob.glob(to + '/*.md'):
    os.remove(old)
for page in glob.glob('docs/wiki/*.md'):
    shutil.copy(page, to)
pages = {os.path.basename(p)[:-3] for p in glob.glob(to + '/*.md')}
if pages != set(order) | {'Home'}:
    sys.exit(f'.github/wiki.py: the order lacks or has too many pages: {pages ^ (set(order) | {"Home"})}')
def link(m):
    path, _, anchor = m[1].partition('#')
    if not path or re.match(r'[a-z]+:', path):
        return m[0]
    page = path[:-3] if path.endswith('.md') else path
    if '/' in page or page not in pages:
        page = repo + '/blob/main/' + os.path.normpath('docs/wiki/' + path)
    return '](' + page + ('#' + anchor if anchor else '') + ')'
for page in pages:
    text = open(f'{to}/{page}.md').read()
    # Examples stay as they are; the wiki shows the name of the page itself.
    parts = re.split(r'(^```.*?^```[^\n]*$)', text, flags=re.S | re.M)
    text = ''.join(p if i % 2 else re.sub(r'\]\(([^)\s]+)\)', link, p) for i, p in enumerate(parts))
    open(f'{to}/{page}.md', 'w').write(re.sub(r'\A# .*\n+', '', text))
open(to + '/_Sidebar.md', 'w').write(f'**[noglobe for {name[lang]}](Home)**\n\n' + ''.join(f'- [{p.replace("-", " ")}]({p})\n' for p in order)
    + f'\n[Repository]({repo}) · [Server](https://noglobe.io/docs/)\n')
open(to + '/_Footer.md', 'w').write(f'These pages come from [clients/{lang}/docs/wiki](https://github.com/noglobeio/noglobe/tree/main/clients/{lang}/docs/wiki): propose changes there.\n')
