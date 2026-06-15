from io import BytesIO
from pathlib import Path
from PIL import Image
from rembg import remove

SUPPORTED_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tiff"}


def remove_background_from_image(source_path: Path, target_path: Path) -> None:
    target_path.parent.mkdir(parents=True, exist_ok=True)

    with source_path.open("rb") as source_file:
        output_bytes = remove(source_file.read())

    # Pylance/Pyright tip uyuşmazlığı kontrolü
    if not isinstance(output_bytes, bytes):
        raise TypeError("rembg fonksiyonundan beklenen bytes formatı dönmedi.")

    with Image.open(source_path).convert("RGBA") as original_image:
        with Image.open(BytesIO(output_bytes)).convert("RGBA") as masked_image:
            if masked_image.size != original_image.size:
                masked_image = masked_image.resize(original_image.size)
            masked_image.save(target_path)


def process_images(
    images_root: Path = Path(r"C:\Users\serha\OneDrive\Desktop\Fisherman Friendly\kaggle_verileri_ile_egitim\images"),
    output_root: Path = Path(r"C:\Users\serha\OneDrive\Desktop\Fisherman Friendly\kaggle_verileri_ile_egitim\maskelenmis_gorseller"),
) -> list[Path]:
    if not images_root.exists():
        raise FileNotFoundError(f"`{images_root}` klasörü bulunamadı.")

    processed_files: list[Path] = []

    # rglob("*") sayesinde Alabalik, Barbun vb. tüm alt klasörler derinlemesine taranır
    for file_path in images_root.rglob("*"):
        if not file_path.is_file():
            continue

        if file_path.suffix.lower() not in SUPPORTED_EXTENSIONS:
            continue

        # Görselin hangi balık klasöründe olduğunu bulur (Örn: "Alabalik" veya "Kirmizi Deniz Cuprsi")
        relative_parent = file_path.parent.relative_to(images_root)
        
        output_name = f"{file_path.stem}.png"
        target_path = output_root / relative_parent / output_name

        # Konsolda hangi kategori/klasör işleniyor anlık takip edebilmek için:
        category = relative_parent.name if relative_parent.name else "Kök Klasör"
        print(f"[{category}] İşleniyor: {file_path.name} -> {target_path.name}")

        try:
            remove_background_from_image(file_path, target_path)
            processed_files.append(target_path)
        except Exception as e:
            print(f"Hata! {file_path.name} işlenirken bir sorun oluştu: {e}")

    return processed_files


def main() -> int:
    print("Görsel işleme optimizasyonu başlatıldı...\n")
    try:
        processed_files = process_images()
    except FileNotFoundError as error:
        print(error)
        return 1

    print("\n" + "="*40)
    if not processed_files:
        print("İşlenecek uygun görsel bulunamadı.")
        return 0

    print(f"İşlem Tamamlandı! Toplam {len(processed_files)} görsel başarıyla maskelendi.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())