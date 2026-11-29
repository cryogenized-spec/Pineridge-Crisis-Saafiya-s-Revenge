#!/usr/bin/env python3
"""Check supplied game audio assets against the recorded import bytes."""
from pathlib import Path
from hashlib import sha256

ROOT = Path(__file__).resolve().parent.parent
EXPECTED = {
    "assets/audio/death_cry.ogg": ("4b4ce3e55236af1da618b54733dfc1490bf22a1393ed8e8675b773a9323f7b65", 15478),
    "assets/audio/death_growl.ogg": ("511412eaa9888feedadbe1fb2e4859b19663858863f8b4113553a14409621d0f", 65791),
    "assets/audio/revolver_shot.ogg": ("f7bddcf1e7ea02f988c5c94f71a864cbdb54efd071f906f6110cf25d28a94922", 18383),
    "assets/audio/revolver_reload.ogg": ("72f719edcdfc41c840d6c3bc85434c45311e4bd8be7aaed958dc433fbac23677", 32173),
    "assets/audio/dog_bark_shepherd.ogg": ("16c98449f1351cdc7a69ff72e3a20f0b70230db82e481aca3afae63be940ae0f", 15925),
    "assets/audio/dog_bark_fox_terrier.ogg": ("28f872e8d13bae5c1f269fe2515d869e6a0cabcdbd1ea40df37d8a7bd2dae4ec", 17898),
    "assets/audio/dog_bark_jack_russell.ogg": ("8ad76ce6d179eb76de49ee6d36a880c4cec84a6b56ac255f69d160a96b8ed2ab", 14111),
    "assets/audio/dog_bark_pitbull.ogg": ("e243cb3b374dcb045382b307917b0841fe9e198ea9bd0d1152cf2bfb4d371440", 13624),
    "assets/audio/akm_reload.ogg": ("bacd2ba5abf5dc7c654f42552cc1ba7c78fb2bacbe0f1eee47ffeffc95c37ecc", 50645),
    "assets/audio/akm_shot.mp3": ("a1771f4e3dd34c1f9a6f19d933eac4ce4b3c31d774d6d349459415538b1ea273", 41212),
    "assets/audio/beretta_84fs_shot.ogg": ("69ad4ebeaa3111be777afe633442e658239db1a76f4b09afbb1c0352751fc6ed", 52785),
    "assets/audio/crowd_shout.ogg": ("819ab2bd87a9e19178d3c273a2eedcd505b488eff61f30f673191f512f14f73a", 53716),
    "assets/audio/cz75_shot.ogg": ("adba3386aaf3593ede53c26e293c7462df4a93d5206f0673e880a4458a0adf57", 65862),
    "assets/audio/saafiya_death.ogg": ("966b61599eec2ca91187c64f3f1214f5d3309b76ed50bb549fa5a63a777a0225", 93822),
    "assets/audio/shotgun_12ga_shot.ogg": ("f25b3c6665517208865a8a82c13badcafe942084b3434fbeaa94e67c0f36f825", 40069),
    "assets/audio/shotgun_pump.ogg": ("139b38862fcd208f9096c507c43b2696275231180786c90f804b4dcf093ba649", 32607),
    "assets/audio/beretta_reload.mp3": ("3afdd731171b3ea6672c1e625ea40047994ad248f509f4ffd182141a3ff3da0d", 22344),
    "assets/audio/cz75_reload.ogg": ("7792e9fee684de6fcea6a956a1f8740f5ac6ede3cdec164d11249b90063ad567", 39636),
    "assets/audio/male_looter_death_1.ogg": ("dddb6b8311f041f427682989adb2f1ccc16eb2b23fcf96359143b7a0856cd2a4", 54378),
    "assets/audio/male_looter_death_2.ogg": ("841dd79d84908f4a5c80e07718a42468c5111214c6c1d533b11716b95a389321", 56704),
}
for name, (digest, size) in EXPECTED.items():
    path = ROOT / name
    if not path.is_file():
        raise SystemExit(f"Missing required audio: {name}")
    contents = path.read_bytes()
    if len(contents) != size or sha256(contents).hexdigest() != digest:
        raise SystemExit(f"Audio checksum mismatch: {name}")
    if name.endswith(".ogg") and (not contents.startswith(b"OggS") or b"\x01vorbis" not in contents[:512]):
        raise SystemExit(f"Invalid Ogg Vorbis codec/header: {name}")
print(f"Validated {len(EXPECTED)} supplied audio assets.")
