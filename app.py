from flask import Flask, request, jsonify
import tensorflow as tf
import numpy as np
import os

app = Flask(__name__)

# Path model
MODEL_PATH = "backend/stock_model.keras"

# Load model dengan aman
try:
    model = tf.keras.models.load_model(MODEL_PATH, safe_mode=False)
except Exception as e:
    print(f"[ERROR] Gagal memuat model: {e}")
    model = None

@app.route("/")
def home():
    return jsonify({"message": "✅ Backend Stock Prediction API aktif!"})

@app.route("/predict", methods=["POST"])
def predict():
    if model is None:
        return jsonify({"error": "Model belum berhasil dimuat."}), 500

    data = request.get_json()

    if "features" not in data:
        return jsonify({"error": "Data input tidak valid. Harus mengandung key 'features'."}), 400

    try:
        features = np.array(data["features"]).reshape(1, -1)
        prediction = model.predict(features)
        return jsonify({"prediction": prediction.tolist()})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 7860))
    app.run(host="0.0.0.0", port=port)
