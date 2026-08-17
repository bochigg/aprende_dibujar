from pathlib import Path
import argparse

from PIL import Image, ImageOps


def recortar_tutorial(
    imagen_path: str,
    filas: int,
    columnas: int,
    salida_dir: str,
    margen_x: int = 0,
    margen_y: int = 0,
    espacio_x: int = 0,
    espacio_y: int = 0,
    borde_interno: int = 0,
    auto_grilla: bool = False,
):
    if filas <= 0 or columnas <= 0:
        raise ValueError("filas y columnas deben ser mayores que cero.")
    if any(valor < 0 for valor in (margen_x, margen_y, espacio_x, espacio_y)):
        raise ValueError("margenes y espacios no pueden ser negativos.")
    if borde_interno < 0:
        raise ValueError("borde_interno no puede ser negativo.")

    imagen_path = Path(imagen_path)
    salida_dir = Path(salida_dir)

    if not imagen_path.exists():
        raise FileNotFoundError(f"No existe la imagen: {imagen_path}")

    salida_dir.mkdir(parents=True, exist_ok=True)

    with Image.open(imagen_path) as original:
        imagen = ImageOps.exif_transpose(original).convert("RGBA")
    ancho, alto = imagen.size

    if auto_grilla:
        limites_x, limites_y = _detectar_grilla(imagen, filas, columnas)
        _guardar_recortes(imagen, limites_x, limites_y, salida_dir, borde_interno)
        return

    ancho_util = ancho - (margen_x * 2) - (espacio_x * (columnas - 1))
    alto_util = alto - (margen_y * 2) - (espacio_y * (filas - 1))

    if ancho_util <= 0 or alto_util <= 0:
        raise ValueError("Los márgenes o espacios son demasiado grandes.")

    ancho_celda = ancho_util / columnas
    alto_celda = alto_util / filas

    contador = 1

    for fila in range(filas):
        for columna in range(columnas):
            izquierda = round(
                margen_x + columna * ancho_celda + columna * espacio_x
            )
            arriba = round(margen_y + fila * alto_celda + fila * espacio_y)
            derecha = round(
                margen_x + (columna + 1) * ancho_celda + columna * espacio_x
            )
            abajo = round(
                margen_y + (fila + 1) * alto_celda + fila * espacio_y
            )

            izquierda += borde_interno
            arriba += borde_interno
            derecha -= borde_interno
            abajo -= borde_interno
            if derecha <= izquierda or abajo <= arriba:
                raise ValueError("borde_interno es demasiado grande para la celda.")

            recorte = imagen.crop((izquierda, arriba, derecha, abajo))

            archivo_salida = salida_dir / f"paso_{contador:02d}.png"
            recorte.save(archivo_salida, "PNG", optimize=False)

            print(f"Creado: {archivo_salida}")
            contador += 1

    print()
    print(f"Listo. Se generaron {contador - 1} imágenes.")
    print(f"Resolución aproximada por paso: {round(ancho_celda)}x{round(alto_celda)}")


def _detectar_grilla(imagen, filas, columnas):
    """Detecta las líneas grises largas que separan las celdas."""
    gris = imagen.convert("L")
    ancho, alto = gris.size
    pixeles = gris.load()
    verticales = [
        sum(185 <= pixeles[x, y] <= 240 for y in range(alto))
        for x in range(ancho)
    ]
    horizontales = [
        sum(185 <= pixeles[x, y] <= 240 for x in range(ancho))
        for y in range(alto)
    ]

    def limites(puntajes, total, cantidad):
        candidatos = [
            indice for indice, puntaje in enumerate(puntajes)
            if puntaje >= total * 0.45
        ]
        grupos = []
        for indice in candidatos:
            if not grupos or indice > grupos[-1][-1] + 1:
                grupos.append([indice])
            else:
                grupos[-1].append(indice)
        candidatos_reales = []
        for grupo in grupos:
            centro = round(sum(grupo) / len(grupo))
            if 2 < centro < total - 3:
                candidatos_reales.append((max(puntajes[i] for i in grupo), centro))
        candidatos_reales.sort(reverse=True)
        internos = sorted(
            centro for _, centro in candidatos_reales[: cantidad - 1]
        )
        if len(candidatos_reales) < cantidad - 1:
            raise ValueError(
                f"No se detectaron {cantidad - 1} separadores; "
                f"se encontraron {len(internos)}. Usá el modo manual."
            )
        return [0, *internos, total]

    return limites(verticales, ancho, columnas), limites(horizontales, alto, filas)


def _guardar_recortes(imagen, limites_x, limites_y, salida_dir, borde_interno):
    contador = 1
    for fila in range(len(limites_y) - 1):
        for columna in range(len(limites_x) - 1):
            izquierda = limites_x[columna] + borde_interno
            arriba = limites_y[fila] + borde_interno
            derecha = limites_x[columna + 1] - borde_interno
            abajo = limites_y[fila + 1] - borde_interno
            if derecha <= izquierda or abajo <= arriba:
                raise ValueError("borde_interno es demasiado grande para la celda.")
            archivo_salida = salida_dir / f"paso_{contador:02d}.png"
            imagen.crop((izquierda, arriba, derecha, abajo)).save(
                archivo_salida, "PNG", optimize=False
            )
            print(f"Creado: {archivo_salida}")
            contador += 1
    print(f"Listo. Se generaron {contador - 1} imágenes con grilla detectada.")


def main():
    parser = argparse.ArgumentParser(
        description="Recorta una imagen maestra de tutorial en pasos individuales."
    )

    parser.add_argument(
        "imagen",
        help="Ruta de la imagen maestra PNG/JPG."
    )

    parser.add_argument(
        "--filas",
        type=int,
        required=True,
        help="Cantidad de filas."
    )

    parser.add_argument(
        "--columnas",
        type=int,
        required=True,
        help="Cantidad de columnas."
    )

    parser.add_argument(
        "--salida",
        required=True,
        help="Carpeta donde guardar paso_01.png, paso_02.png, etc."
    )

    parser.add_argument(
        "--margen-x",
        type=int,
        default=0,
        help="Margen izquierdo y derecho en píxeles."
    )

    parser.add_argument(
        "--margen-y",
        type=int,
        default=0,
        help="Margen superior e inferior en píxeles."
    )

    parser.add_argument(
        "--espacio-x",
        type=int,
        default=0,
        help="Separación horizontal entre cuadros en píxeles."
    )

    parser.add_argument(
        "--espacio-y",
        type=int,
        default=0,
        help="Separación vertical entre cuadros en píxeles."
    )

    parser.add_argument(
        "--borde-interno",
        type=int,
        default=0,
        help="Pixeles a quitar dentro de cada recorte para limpiar bordes."
    )

    parser.add_argument(
        "--auto-grilla",
        action="store_true",
        help="Detecta automáticamente las líneas separadoras de la plantilla."
    )

    args = parser.parse_args()

    recortar_tutorial(
        imagen_path=args.imagen,
        filas=args.filas,
        columnas=args.columnas,
        salida_dir=args.salida,
        margen_x=args.margen_x,
        margen_y=args.margen_y,
        espacio_x=args.espacio_x,
        espacio_y=args.espacio_y,
        borde_interno=args.borde_interno,
        auto_grilla=args.auto_grilla,
    )


if __name__ == "__main__":
    main()
