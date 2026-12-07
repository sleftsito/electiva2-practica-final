import unittest

from app import app, greeting


class GreetingTests(unittest.TestCase):
    def test_default_greeting(self):
        self.assertEqual(greeting(), "¡Hola, mundo!")

    def test_custom_greeting(self):
        self.assertEqual(greeting("DevOps"), "¡Hola, DevOps!")


class HttpTests(unittest.TestCase):
    def setUp(self):
        app.config["TESTING"] = True
        self.client = app.test_client()

    def test_home_returns_hello_world(self):
        response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertIn("¡Hola, mundo!", response.get_data(as_text=True))

    def test_home_accepts_query_parameters(self):
        response = self.client.get("/?utm_source=chatgpt.com")
        self.assertEqual(response.status_code, 200)
        self.assertIn("¡Hola, mundo!", response.get_data(as_text=True))

    def test_health_check(self):
        response = self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json(), {"status": "ok"})

    def test_unknown_route_returns_404(self):
        self.assertEqual(self.client.get("/missing").status_code, 404)


if __name__ == "__main__":
    unittest.main()
