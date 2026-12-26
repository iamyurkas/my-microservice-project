from unittest.mock import patch

from django.db import DatabaseError
from django.test import SimpleTestCase


class HealthCheckTests(SimpleTestCase):

    def test_health_endpoint(self):
        response = self.client.get("/health/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "ok")

    @patch("config.views.connection")
    def test_readiness_with_database(self, connection):
        response = self.client.get("/ready/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["database"], "connected")

    @patch("config.views.connection")
    def test_readiness_without_database(self, connection):
        connection.cursor.side_effect = DatabaseError("Unavailable")

        response = self.client.get("/ready/")

        self.assertEqual(response.status_code, 503)
        self.assertEqual(response.json()["database"], "disconnected")
