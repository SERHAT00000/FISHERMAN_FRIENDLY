# export_temiz.py
import tensorflow as tf
import json

model = tf.keras.models.load_model('balik_modeli224x224.h5')

# Düz TFLite - hiç metadata yok
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()

with open('balik_modeli224x224_temiz.tflite', 'wb') as f:
    f.write(tflite_model)

print(f"Boyut: {len(tflite_model)/1024/1024:.2f} MB")
print("Tamamlandi!")