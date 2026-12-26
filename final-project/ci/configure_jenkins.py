#!/usr/bin/env python3

import argparse
import base64
import http.cookiejar
import json
import subprocess
import urllib.request
import urllib.error
import xml.etree.ElementTree as ET
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--build", action="store_true")
args = parser.parse_args()

ROOT = Path(__file__).resolve().parents[1]
URL = "http://127.0.0.1:8080"
JOB = "final-project"
CREDENTIAL_ID = "gitops-deploy-key"

secret = json.loads(subprocess.check_output([
    "kubectl", "--context", "final-project-eks",
    "-n", "jenkins", "get", "secret", "jenkins",
    "-o", "json"
], text=True))["data"]

username = base64.b64decode(
    secret["jenkins-admin-user"]
).decode()

password = base64.b64decode(
    secret["jenkins-admin-password"]
).decode()

authorization = base64.b64encode(
    f"{username}:{password}".encode()
).decode()

headers = {
    "Authorization": f"Basic {authorization}"
}

opener = urllib.request.build_opener(
    urllib.request.ProxyHandler({}),
    urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar())
)


def api(path, data=None, content_type=None):
    request_headers = headers.copy()

    if content_type:
        request_headers["Content-Type"] = content_type

    request = urllib.request.Request(
        URL + path,
        data=data,
        headers=request_headers
    )

    with opener.open(request, timeout=60) as response:
        return response.read()


def exists(path):
    try:
        api(path)
        return True
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return False
        raise


crumb = json.loads(api("/crumbIssuer/api/json"))
headers[crumb["crumbRequestField"]] = crumb["crumb"]

credential_path = "/credentials/store/system/domain/_"

if not exists(
    f"{credential_path}/credential/{CREDENTIAL_ID}/api/json"
):
    private_key = (
        Path.home() / ".ssh/final-project-gitops"
    ).read_text()

    credential = ET.Element(
        "com.cloudbees.jenkins.plugins.sshcredentials.impl.BasicSSHUserPrivateKey"
    )

    for key, value in {
        "scope": "GLOBAL",
        "id": CREDENTIAL_ID,
        "description": "GitHub deploy key for final GitOps branch",
        "username": "git"
    }.items():
        ET.SubElement(credential, key).text = value

    key_source = ET.SubElement(
        credential,
        "privateKeySource",
        {
            "class":
                "com.cloudbees.jenkins.plugins.sshcredentials.impl."
                "BasicSSHUserPrivateKey$DirectEntryPrivateKeySource"
        }
    )

    ET.SubElement(key_source, "privateKey").text = private_key

    api(
        f"{credential_path}/createCredentials",
        ET.tostring(credential, encoding="utf-8"),
        "application/xml"
    )

    print("Jenkins SSH credential created.")
else:
    print("Jenkins SSH credential already exists.")

job_xml = (ROOT / "ci/jenkins-job.xml").read_bytes()

if exists(f"/job/{JOB}/api/json"):
    api(f"/job/{JOB}/config.xml", job_xml, "application/xml")
    print("Jenkins pipeline updated.")
else:
    api(f"/createItem?name={JOB}", job_xml, "application/xml")
    print("Jenkins pipeline created.")

if args.build:
    api(f"/job/{JOB}/build", b"")
    print("Build triggered.")

print(f"Pipeline URL: {URL}/job/{JOB}/")
