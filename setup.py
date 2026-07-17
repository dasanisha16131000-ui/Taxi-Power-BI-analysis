from setuptools import find_packages, setup

# Corrected to include the space: '-e .'
HYPHEN_E_DOT = '-e .'

def get_requirements(file_path):
    """
    Reads the requirements.txt file and returns a list of dependencies,
    excluding the editable install flag '-e .'.
    """
    requirements = []
    try:
        with open(file_path) as file_obj:
            # Read lines and strip both newlines and trailing whitespace
            requirements = [req.strip() for req in file_obj.readlines()]
            
            if HYPHEN_E_DOT in requirements:
                requirements.remove(HYPHEN_E_DOT)
    except FileNotFoundError:
        print(f"Warning: {file_path} not found. Proceeding with empty requirements.")
    
    return requirements

# Using relative path 'requirements.txt' so it works on ANY machine
requirements_list = get_requirements('requirements.txt')
print("Packages to install:", requirements_list)

setup(
    name="new_york_taxi_analysis",
    version="0.0.1",
    author="Anish",
    author_email="anish4398nov@gmail.com", 
    description="An end-to-end BigQuery SQL and Python EDA project on NYC Taxi data.",
    install_requires=requirements_list,
    packages=find_packages(), 
)