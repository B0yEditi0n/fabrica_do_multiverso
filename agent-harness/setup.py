from setuptools import setup, find_namespace_packages

setup(
    name="cli-anything-fabrica",
    version="1.0.0",
    description="CLI do Fábrica do Multiverso: fichas de Mutantes & Malfeitores 3e "
                "(motor de regras do próprio app via Flutter).",
    packages=find_namespace_packages(include=["cli_anything.*"]),
    package_data={
        "cli_anything.fabrica": ["skills/*.md", "dart/*.dart", "README.md"],
    },
    install_requires=[
        "click>=8.0.0",
        "prompt-toolkit>=3.0.0",
    ],
    extras_require={"test": ["pytest>=7"]},
    entry_points={
        "console_scripts": [
            "cli-anything-fabrica=cli_anything.fabrica.fabrica_cli:main",
        ],
    },
    python_requires=">=3.10",
)
