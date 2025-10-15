import tensorflow as tf

# Load model lama
model = tf.keras.models.load_model("backend/stock_model.h5")

# Simpan model baru dalam format Keras (v3)
model.save("backend/stock_model.keras", save_format="keras")
print("Model berhasil dikonversi ke stock_model.keras")
