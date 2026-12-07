import pytest
from app.main import app


@pytest.fixture
def client():
    app.config["TESTING"] = True

    with app.test_client() as client:
        yield client


def test_home_endpoint(client):
    response = client.get("/")
    assert response.status_code == 200
    assert response.json["status"] == "running"
    assert response.json["version"] == "1.1.0"


def test_health_endpoint(client):
    response = client.get("/health")
    assert response.status_code == 200


def test_version_endpoint(client):
    response = client.get("/version")
    assert response.status_code == 200
    assert response.json["version"] == "1.1.0"


def test_get_tasks(client):
    response = client.get("/tasks")
    assert response.status_code == 200


def test_create_task(client):
    response = client.post(
        "/tasks",
        json={"title": "Learn Azure"}
    )
    assert response.status_code == 201


def test_create_task_without_title(client):
    response = client.post("/tasks", json={})
    assert response.status_code == 400
