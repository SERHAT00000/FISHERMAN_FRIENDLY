import os
import json
import numpy as np
import matplotlib.pyplot as plt
from io import BytesIO
from PIL import Image
from rembg import remove
import tensorflow as tf
from tensorflow.keras.models import load_model
from tensorflow.keras.preprocessing import image
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input

# --- 1. AYARLAR ---
MODEL_YOLU = 'balik_modeli224x224.h5'
JSON_YOLU = 'sinif_indeksleri.json'

# --- 2. MODEL VE SINIF DICTIONARY YÜKLEME ---
if os.path.exists(MODEL_YOLU) and os.path.exists(JSON_YOLU):
    print("Model ve sınıf indeksleri yükleniyor, lütfen bekleyin...")
    model = load_model(MODEL_YOLU)
    with open(JSON_YOLU, 'r', encoding='utf-8') as f:
        class_indices = json.load(f)
    # Sayısal indeksi sınıf ismine dönüştürmek için
    labels = {v: k for k, v in class_indices.items()}
    print("Yükleme başarılı. Sistem hazır.")
    print(f"Tanımlı Sınıflar: {list(class_indices.keys())}\n")
else:
    print(f"[!] HATA: {MODEL_YOLU} veya {JSON_YOLU} dosyası bulunamadı.")
    print("Lütfen önce eğitim kodunu çalıştırarak gerekli dosyaları oluşturun.")
    exit()

# --- 3. GÖRSEL İŞLEME VE MASKELEME FONKSİYONU ---
def gorsel_hazirla_ve_maskele(resim_yolu):
    """
    Girdiyi rembg kütüphanesi ile maskeler, eğitim veri setindeki
    RGB formatına ve 224x224 boyutuna getirir.
    """
    # Orijinal görseli yükleme (Görselleştirme için)
    orijinal_resim = Image.open(resim_yolu).convert("RGB")
    
    # Arka planı rembg ile temizleme
    with open(resim_yolu, "rb") as f:
        girdi_bytes = f.read()
        cikti_bytes = remove(girdi_bytes)
        assert isinstance(cikti_bytes, bytes)
        
    # Maskelenmiş veriyi PIL Image formatına dönüştürme
    maskeli_resim_rgba = Image.open(BytesIO(cikti_bytes)).convert("RGBA")
    
    # Keras ImageDataGenerator (RGB) veri formatına uyum sağlamak amacıyla
    # saydam arka planı siyaha dönüştürerek RGB formatına geçiş:
    arka_plan = Image.new("RGBA", maskeli_resim_rgba.size, (0, 0, 0, 255))
    alfali_bilesim = Image.alpha_composite(arka_plan, maskeli_resim_rgba)
    maskeli_resim_rgb = alfali_bilesim.convert("RGB")
    
    # Model giriş boyutuna (224, 224) ölçekleme
    maskeli_resim_son = maskeli_resim_rgb.resize((224, 224))
    
    return orijinal_resim, maskeli_resim_son

# --- 4. TAHMİN FONKSİYONU ---
def tek_resim_tahmin_et(resim_yolu, guven_esigi=60.0):
    try:
        # Görseli rembg algoritmasından geçirip matrise dönüştürme
        orijinal_img, maskeli_img = gorsel_hazirla_ve_maskele(resim_yolu)
        
        img_array = image.img_to_array(maskeli_img)
        img_array = np.expand_dims(img_array, axis=0)
        
        # MobileNetV2 için normalizasyon (-1 ile 1 aralığı)
        img_array = preprocess_input(img_array)
        
        # Model tahmini
        predictions = model.predict(img_array, verbose=0)
        score_idx = np.argmax(predictions, axis=1)[0]
        guven_orani = np.max(predictions) * 100
        
        tahmin_sinif = labels[score_idx]
        
        # Grafik arayüz kurulumu
        fig, axes = plt.subplots(1, 2, figsize=(12, 6))
        
        # 'Not_Fish' sınıfı veya düşük güven skoru denetimi
        if tahmin_sinif == 'Not_Fish' or guven_orani < guven_esigi:
            print("\n" + "="*40)
            print("TAHMİN : Bu bir balık değil!")
            print(f"GÜVEN  : %{guven_orani:.2f}")
            print("="*40)
            grafik_basligi = f"Balık Değil (%{guven_orani:.2f})"
        else:
            print("\n" + "="*40)
            print(f"TAHMİN : {tahmin_sinif}")
            print(f"GÜVEN  : %{guven_orani:.2f}")
            print("="*40)
            grafik_basligi = f"Tahmin: {tahmin_sinif} (%{guven_orani:.2f})"
        
        # Sol Panel: Kullanıcının yüklediği ham görsel
        axes[0].imshow(orijinal_img)
        axes[0].set_title("Girdi (Orijinal Görsel)")
        axes[0].axis('off')
        
        # Sağ Panel: rembg ile temizlenmiş ve modele beslenen görsel
        axes[1].imshow(maskeli_img)
        axes[1].set_title(grafik_basligi)
        axes[1].axis('off')
        
        plt.tight_layout()
        plt.show()

    except Exception as e:
        print(f"\n[!] Görsel işleme hatası: {e}")

# --- 5. ANA DÖNGÜ ---
print("*"*45)
print("       BALIK TANIMA SİSTEMİ (REMBG)      ")
print("  Çıkmak için 'q' yazıp Enter'a basın.   ")
print("*"*45)

while True:
    girdi = input("\nTest edilecek resmin yolunu giriniz: ").strip()
    
    if girdi.lower() == 'q':
        print("Program sonlandırılıyor.")
        break
    
    # Olası tırnak işaretlerini temizleme
    temiz_yol = girdi.replace('"', '').replace("'", "")
    
    if os.path.exists(temiz_yol):
        tek_resim_tahmin_et(temiz_yol)
    else:
        print(f"[!] Belirtilen yolda dosya bulunamadı: {temiz_yol}")