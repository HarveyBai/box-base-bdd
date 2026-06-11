import requests

BASE_URL = "http://localhost:8080"


def before_all(context):
    context.base_url = BASE_URL
    context.session = requests.Session()
