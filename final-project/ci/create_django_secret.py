#!/usr/bin/env python3

import base64
import json
import secrets
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NAMESPACE = "django"
SECRET_NAME = "final-project-django-secrets"


def read(*args):
    return subprocess.check_output(
        args, cwd=ROOT, text=True
    ).strip()


outputs = json.loads(read("terraform", "output", "-json"))


def output(name):
    return outputs[name]["value"]


cluster = output("eks_cluster_name")
kubectl = ["kubectl", "--context", cluster]

server = read(
    *kubectl, "config", "view", "--minify",
    "-o", "jsonpath={.clusters[0].cluster.server}"
)

if server != output("eks_cluster_endpoint"):
    raise SystemExit("Kubernetes context does not match Terraform EKS endpoint")

secret_arn = output("database_master_user_secret_arn")
region = secret_arn.split(":")[3]

credentials = json.loads(read(
    "aws", "secretsmanager", "get-secret-value",
    "--region", region,
    "--secret-id", secret_arn,
    "--query", "SecretString",
    "--output", "text"
))

namespace = read(
    *kubectl, "create", "namespace", NAMESPACE,
    "--dry-run=client", "-o", "json"
)

subprocess.run(
    [*kubectl, "apply", "--server-side", "-f", "-"],
    input=namespace, text=True, check=True
)

existing = read(
    *kubectl, "-n", NAMESPACE, "get", "secret",
    SECRET_NAME, "--ignore-not-found", "-o", "json"
)

existing_data = json.loads(existing).get("data", {}) if existing else {}

values = {
    "POSTGRES_HOST": output("database_endpoint"),
    "POSTGRES_PORT": str(output("database_port")),
    "POSTGRES_DB": output("database_name"),
    "POSTGRES_USER": credentials["username"],
    "POSTGRES_PASSWORD": credentials["password"],
    "DJANGO_SECRET_KEY": secrets.token_urlsafe(64),
}

data = {
    key: base64.b64encode(value.encode()).decode()
    for key, value in values.items()
}

if "DJANGO_SECRET_KEY" in existing_data:
    data["DJANGO_SECRET_KEY"] = existing_data["DJANGO_SECRET_KEY"]

manifest = {
    "apiVersion": "v1",
    "kind": "Secret",
    "metadata": {
        "name": SECRET_NAME,
        "namespace": NAMESPACE,
    },
    "type": "Opaque",
    "data": data,
}

subprocess.run(
    [*kubectl, "apply", "--server-side", "-f", "-"],
    input=json.dumps(manifest), text=True, check=True
)

print("Django Kubernetes Secret configured successfully.")
