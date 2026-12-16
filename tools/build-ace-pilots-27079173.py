"""Build the offline Ace Pilots variant from the pinned MIT release binary."""
import hashlib
from pathlib import Path
import sys

def adapt(folder):
    data = bytearray((folder / 'acepilots_hook-26002268.dll').read_bytes())
    if hashlib.sha256(data).hexdigest() != 'fc31be8f32ed99f93d457b528fb9699ad741d14444be178ddb5fee763a997cf6':
        raise ValueError('Unknown Ace Pilots binary')
    # Keep the full signature comparison. Select the rank getter that uses
    # PilotRank, not the nearby variant that derives rank from a score.
    for offset, before, after in (
        (0x2bc46, '96ef12ff', 'c67311ff'),
        (0x785e, '800b8701', '50568701'),  # FName::ToString
        (0x7894, 'd0acc40d', 'd01cc70d'),  # GUObjectArray
    ):
        if data[offset:offset+4] != bytes.fromhex(before):
            raise ValueError(f'Unexpected bytes at {offset:#x}')
        data[offset:offset+4] = bytes.fromhex(after)
    (folder / 'acepilots_hook-27079173.dll').write_bytes(data)

if __name__ == '__main__':
    adapt(Path(sys.argv[1]))
