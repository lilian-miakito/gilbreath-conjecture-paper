"""Exercise prefix, telemetry, window replay, resume and join on a small run."""
from pathlib import Path
from tempfile import TemporaryDirectory

from run import Evidence, FILE_FINAL, config, digest, run
from certificat import require

binary = Path(__file__).resolve().parents[1] / "build/campaign"
plan = config({name: digest(binary / name) for name in ("frontiere", "exact")})
plan.update(prefix_stop=10**9, workers=2, target=[2, 1_003_000_000], width=2_000_000)
plan["target_count"] = 50992149  # Independent segmented sieve on [10^9, 10^9 + 3,000,000).
with TemporaryDirectory() as tmp:
    store = Evidence(Path(tmp))
    run(store, plan, binary, Path(tmp)/"progress")
    final = store.read(FILE_FINAL)
    require(final["fenetres"] == 2, "Wrong number of windows")
    run(store, plan, binary, Path(tmp)/"progress")
    require(store.read(FILE_FINAL) == final, "Resume changed the verdict")
