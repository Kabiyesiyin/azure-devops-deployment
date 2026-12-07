from flask import Flask, jsonify, request

app = Flask(__name__)

tasks = [
    {"id": 1, "title": "Learn Docker", "completed": False},
    {"id": 2, "title": "Learn Terraform", "completed": False}
]


@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "application": "Azure Task Management API",
        "status": "running",
        "version": "1.1.0"
    })


@app.route("/health", methods=["GET"])
def health():
    return jsonify({"status": "healthy"}), 200


@app.route("/version", methods=["GET"])
def version():
    return jsonify({"version": "1.1.0"})


@app.route("/tasks", methods=["GET"])
def get_tasks():
    return jsonify(tasks)


@app.route("/tasks", methods=["POST"])
def create_task():
    data = request.get_json(silent=True)

    if not data or not isinstance(data.get("title"), str) or not data["title"].strip():
        return jsonify({"error": "A valid task title is required"}), 400

    new_task = {
        "id": max((task["id"] for task in tasks), default=0) + 1,
        "title": data["title"].strip(),
        "completed": False
    }

    tasks.append(new_task)

    return jsonify(new_task), 201


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
