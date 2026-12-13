import argparse
from pathlib import Path

import soundfile as sf


REVISION = "7936080b41163874f38610f46f438e2c0757f9fd"
SELECTED = (0, 1, 2, 1, 6, 0, 0, 2, 1, 1, 1, 3, 1, 1, 3, 2, 2, 0, 2, 1)
ROLES = {
	"mage": ("An English woman of twenty eight, light husky alto, wry, playful self-confidence, contemporary London accent, intimate and very conversational", "Hold on. I've got a much better idea. Let's do it my way this time."),
	"knight": ("Young adult man, understated, warm middle register, dry sardonic British accent, conversational, quietly nervous", "Well, I suppose we could try that. And if you're wrong, what then?"),
	"bear": ("Burly adult male, gravelly low baritone, rough Scottish accent, booming animated comic voice with a short temper", "Hang on! You want me to run in there on my own? Oh, come on!"),
	"rogue": ("A young adult woman with a sharp bright American voice, punchy, fast, impulsive, irreverent and excited", "Okay, so we get in, grab the stuff and we get out. Easy, right?"),
}
SCRIPT = [
	("mage", "soft conspiratorial, confident smile, beat after Right", "Right. I've got a plan."),
	("knight", "quietly skeptical, genuinely worried, questioning", "What if it goes wrong?"),
	("mage", "instantly dismissive, matter of fact, with a smirk", "It won't."),
	("mage", "giving brisk confident orders, emphasis on ten", "Bear, buy us ten seconds."),
	("bear", "yelling incredulously in absolute panic while running for his life, emphasis on TWO", "It's been two!"),
	("mage", "urgent clipped command, stress the last word", "Rogue, grab the embers!"),
	("mage", "determined, calling out while running", "I'll get the gate!"),
	("mage", "shouting in breathless fear, running away", "Right behind you!"),
	("mage", "hushed, guilty, worried, voice trailing off", "Knight? You're the last one."),
	("knight", "deadpan, very soft, suddenly realizing something terrible", "Oh."),
	("rogue", "shouting urgently, sharp and fast", "Go left!"),
	("bear", "shouting in frustration, very clear diction, stressed and loud, natural American accent", "Your other left!"),
	("mage", "sudden frantic warning shout", "Get down!"),
	("rogue", "voice cracking with panic, yelling", "He's right there!"),
	("knight", "close mic, very tense breathy whisper, pause then a firm urgent whisper", "Guys. Quiet."),
	("knight", "under his breath, determined, short and sharp", "Now."),
	("rogue", "ecstatic loud cheer of relief", "Yes!"),
	("bear", "delighted shout, incredulous relief", "He did it!"),
	("mage", "amused, smug and teasing, pretending everything went perfectly", "See? Just like I planned."),
	("knight", "dry sarcastic mutter, utterly unconvinced", "Sure."),
]
DELIVERY = {4: "It's been TWO!", 14: "Guys... quiet."}


def main():
	parser = argparse.ArgumentParser(description="Direct the English cast of The Plan with VoxCPM2")
	parser.add_argument("directory", type=Path)
	parser.add_argument("--model", type=Path)
	parser.add_argument("--takes", type=int, nargs="+")
	parser.add_argument("--lines", type=int, nargs="+", default=range(len(SCRIPT)))
	args = parser.parse_args()
	import torch
	from voxcpm import VoxCPM

	if not args.model:
		from huggingface_hub import snapshot_download
		args.model = snapshot_download("openbmb/VoxCPM2", revision=REVISION)
	model = VoxCPM(str(args.model), enable_denoiser=False, optimize=False)
	args.directory.mkdir(parents=True, exist_ok=True)

	def record(stem, seed, direction, words, reference=None):
		path = args.directory / (stem + ".flac")
		if not path.exists():
			torch.manual_seed(seed)
			wave = model.generate(text=f"({direction}){words}", reference_wav_path=str(reference) if reference else None,
				inference_timesteps=10, cfg_value=2.0, max_len=125 if reference else 175, retry_badcase=False)
			sf.write(path, wave, model.tts_model.sample_rate, subtype="PCM_24")
			print(stem, round(sf.info(path).duration, 2), flush=True)
		return path

	voices = {name: record(name, 908 + i, style, text) for i, (name, (style, text)) in enumerate(ROLES.items())}
	for i in args.lines:
		for take in args.takes or [SELECTED[i]]:
			role, direction, words = SCRIPT[i]
			record(f"{i:02}-{take}", 2100 + 100 * take + i, direction, DELIVERY.get(i, words), voices[role])


if __name__ == "__main__":
	main()
