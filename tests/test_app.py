import pytest
from fastapi.testclient import TestClient
from app import app, add, divide

client = TestClient(app)


def test_add():
    assert add(2, 3) == 5


def test_add_negative():
    assert add(-2, 3) == 1


def test_divide():
    assert divide(10, 2) == 5


def test_divide_by_zero():
    with pytest.raises(ValueError):
        divide(10, 0)


def test_health():
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "healthy"}


def test_add_endpoint():
    response = client.post(
        "/add",
        json={"a": 2, "b": 3}
    )

    assert response.status_code == 200
    assert response.json() == {"result": 5}


def test_divide_endpoint():
    response = client.post(
        "/divide",
        json={"a": 10, "b": 2}
    )

    assert response.status_code == 200
    assert response.json() == {"result": 5}


def test_divide_endpoint_by_zero():
    response = client.post(
        "/divide",
        json={"a": 10, "b": 0}
    )

    assert response.status_code == 400
