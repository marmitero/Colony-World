"""Current P1.2.1 smoke entry point."""
import pathlib,runpy
runpy.run_path(str(pathlib.Path(__file__).with_name("smoke_p1_2_1.py")),run_name="__main__")
