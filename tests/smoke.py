"""Current P0.14 smoke entry point."""
import pathlib,runpy
runpy.run_path(str(pathlib.Path(__file__).with_name("smoke_p14.py")),run_name="__main__")
