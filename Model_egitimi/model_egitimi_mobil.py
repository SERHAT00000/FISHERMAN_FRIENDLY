import os
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
import json
from sklearn.model_selection import train_test_split
from sklearn.metrics import confusion_matrix, classification_report, accuracy_score

# TensorFlow ve Keras düzenlemeleri
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.applications.mobilenet_v2 import preprocess_input
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.models import Model
from tensorflow.keras.layers import Dense, Dropout
from tensorflow.keras.callbacks import EarlyStopping

# 1. VERİ SETİNİN HAZIRLANMASI
dir = os.path.join(os.getcwd(), 'maskelenmis_gorseller')  # Görsellerin bulunduğu klasörün yolu
label = []
path = []

# Desteklenen görsel uzantıları
DESTEKLENEN_UZANTILAR = ('.png', '.jpg', '.jpeg', '.bmp', '.webp')

if not os.path.exists(dir):
    print(f"Hata: {dir} yolu bulunamadı! Lütfen yolu kontrol edin.")
else:
    print("Veriler taranıyor...")
    for dirname, _, filenames in os.walk(dir):
        # GT ve NA_ klasörlerini atla
        if 'GT' in dirname or 'NA_Fish_Dataset' in dirname:
            continue
            
        for filename in filenames:
            if filename.lower().endswith(DESTEKLENEN_UZANTILAR):
                label.append(os.path.split(dirname)[1])
                path.append(os.path.join(dirname, filename))

    df = pd.DataFrame({'path': path, 'label': label})
    
    # 'images' klasörünün kendisini etiket olarak almasını engelle
    df = df[df['label'] != 'maskelenmis_gorseller']
    
    if len(df) == 0:
        print("Hata: Hiç görsel bulunamadı! Lütfen klasör yapısını ve dosya uzantılarını kontrol edin.")
    else:
        df['label'] = df['label'].astype('category')
        
        # Not_Fish sınıfı kontrolü
        siniflar = df['label'].unique().tolist()
        if 'Not_Fish' not in siniflar:
            print("\n[!] UYARI: 'Not_Fish' sınıfı bulunamadı!")
            print("    Lütfen 'maskelenmis_gorseller/Not_Fish' klasörüne balık olmayan görseller ekleyin.\n")
        else:
            not_fish_sayisi = len(df[df['label'] == 'Not_Fish'])
            print(f"'Not_Fish' sınıfında {not_fish_sayisi} görsel bulundu.")
        
        print(f"Toplam görsel sayısı: {len(df)}")
        print(f"Tespit edilen sınıf sayısı: {len(df['label'].unique())}")
        print(f"Sınıflar: {sorted(siniflar)}")
        
        # Sınıf dağılımını göster
        print("\nSınıf dağılımı:")
        print(df['label'].value_counts().to_string())

        # 2. VERİ BÖLME VE GENERATOR'LARIN OLUŞTURULMASI
        X_train, X_test = train_test_split(df, test_size=0.2, random_state=42, stratify=df['label'])

        image_shape = (224, 224, 3)

        # ImageDataGenerator - augmentation ile
        trainGen = ImageDataGenerator(
            preprocessing_function=preprocess_input, 
            validation_split=0.3,
            rotation_range=20,
            width_shift_range=0.2,
            height_shift_range=0.2,
            horizontal_flip=True,
            zoom_range=0.15
        )
        testGen = ImageDataGenerator(preprocessing_function=preprocess_input)

        X_train_img = trainGen.flow_from_dataframe(
            dataframe=X_train, x_col='path', y_col='label',
            class_mode='categorical', subset='training', 
            color_mode='rgb', batch_size=32, target_size=(224, 224)
        )

        X_val_img = trainGen.flow_from_dataframe(
            dataframe=X_train, x_col='path', y_col='label',
            class_mode='categorical', subset='validation', 
            color_mode='rgb', batch_size=32, target_size=(224, 224)
        )

        X_test_img = testGen.flow_from_dataframe(
            dataframe=X_test, x_col='path', y_col='label',
            class_mode='categorical', color_mode='rgb', 
            batch_size=32, shuffle=False, target_size=(224, 224)
        )

        # 3. MODEL MİMARİSİ (Transfer Learning)
        pre_trained = MobileNetV2(include_top=False, pooling='avg', input_shape=image_shape)
        pre_trained.trainable = False 

        x = Dense(256, activation='relu')(pre_trained.output)
        x = Dropout(0.5)(x)
        x = Dense(128, activation='relu')(x)
        x = Dropout(0.3)(x)
        output = Dense(len(df['label'].unique()), activation='softmax')(x)

        model = Model(inputs=pre_trained.input, outputs=output)
        model.compile(loss='categorical_crossentropy', optimizer='adam', metrics=['accuracy'])

        # 4. EĞİTİM
        print("\nEğitim başlıyor...")
        early_stop = EarlyStopping(monitor='val_loss', patience=5, restore_best_weights=True)
        results = model.fit(
            X_train_img,
            epochs=30,
            validation_data=X_val_img,
            callbacks=[early_stop]
        )

        # 5. DEĞERLENDİRME VE GÖRSELLEŞTİRME
        print("\nModel değerlendiriliyor...")
        pred = model.predict(X_test_img)
        pred = np.argmax(pred, axis=1)

        labels = {v: k for k, v in X_test_img.class_indices.items()}
        pred_labels = [labels[p] for p in pred]

        print(f"\nDoğruluk Skoru: {accuracy_score(X_test['label'].astype(str), pred_labels)}")
        
        # Sınıf isimlerini al
        target_names = list(X_test_img.class_indices.keys())
        
        print(classification_report(X_test['label'].astype(str), pred_labels, target_names=target_names))

        # Karmaşıklık Matrisi
        plt.figure(figsize=(12, 10))
        cm = confusion_matrix(X_test['label'].astype(str), pred_labels, labels=target_names)
        sns.heatmap(cm, annot=True, fmt='d', xticklabels=target_names, yticklabels=target_names)
        plt.title('Confusion Matrix')
        plt.xticks(rotation=45, ha='right')
        plt.tight_layout()
        plt.show()

        # 6. MODELİ KAYDETME
        print("\n" + "="*30)
        print("MODEL VE SINIF İNDEKSLERİ KAYDEDİLİYOR...")
        
        model.save('balik_modeli224x224.h5')
        
        with open('sinif_indeksleri.json', 'w', encoding='utf-8') as f:
            json.dump(X_train_img.class_indices, f, ensure_ascii=False)
            
        print("Kayıt başarılı: 'balik_modeli224x224.h5' ve 'sinif_indeksleri224x224.json' oluşturuldu.")
        print("="*30)
