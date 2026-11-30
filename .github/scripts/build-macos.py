"""Build a relocatable app with upstream's freezer and prebuilt dependencies."""

import os
import runpy
import shutil
import sys
import tempfile
from argparse import Namespace
from pathlib import Path

from bypy.constants import SRC, build_dir


def main() -> None:
    output = Path(sys.argv[1]).resolve()
    source = Path(SRC)
    os.chdir(source)

    args = Namespace(dont_strip=True, extra_program_data=os.environ['GITHUB_SHA'])
    setup = runpy.run_path(source / 'bypy' / 'init_env.py', run_name='program')
    freezer = runpy.run_path(source / 'bypy' / 'macos', init_globals={'init_env': setup})

    class AppBundle(freezer['Freeze']):
        def makedmg(self, app: str, name: str) -> None:
            shutil.move(app, output)

    with tempfile.TemporaryDirectory(prefix='kitty-freeze-') as work:
        extension_dir = Path(work) / 'extensions'
        extension_dir.mkdir()
        build_dir(work)
        setup['build_c_extensions'](str(extension_dir), args)
        AppBundle(str(extension_dir / 'kitty.app'), dont_strip=True, skip_tests=True)


if __name__ == '__main__':
    main()
