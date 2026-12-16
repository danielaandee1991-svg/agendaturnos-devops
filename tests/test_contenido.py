"""Pruebas básicas del contenido de AgendaTurnos (ejecutar con: python -m unittest discover -s tests -v)."""
import os
import unittest
from html.parser import HTMLParser

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")


def leer(nombre):
    with open(os.path.join(RAIZ, nombre), encoding="utf-8") as archivo:
        return archivo.read()


class RecolectorEnlaces(HTMLParser):
    def __init__(self):
        super().__init__()
        self.referencias = []

    def handle_starttag(self, tag, attrs):
        for nombre, valor in attrs:
            if nombre in ("href", "src") and valor:
                self.referencias.append(valor)


class PruebasContenido(unittest.TestCase):
    def test_archivos_requeridos_existen(self):
        for archivo in ("index.html", "verificacion.html", "styles.css"):
            self.assertTrue(os.path.isfile(os.path.join(RAIZ, archivo)), archivo)

    def test_index_contiene_secciones_minimas(self):
        html = leer("index.html")
        for texto in ("AgendaTurnos", "Especialidades", "Horarios disponibles", "Solicitar hora", "formulario-solicitud"):
            self.assertIn(texto, html)

    def test_verificacion_contiene_estado(self):
        self.assertIn("Servicio operativo", leer("verificacion.html"))

    def test_no_usa_recursos_externos(self):
        for archivo in ("index.html", "verificacion.html"):
            recolector = RecolectorEnlaces()
            recolector.feed(leer(archivo))
            for referencia in recolector.referencias:
                self.assertFalse(referencia.startswith(("http://", "https://", "//")), f"{archivo} -> {referencia}")

    def test_enlaces_internos_apuntan_a_archivos_existentes(self):
        for archivo in ("index.html", "verificacion.html"):
            recolector = RecolectorEnlaces()
            recolector.feed(leer(archivo))
            for referencia in recolector.referencias:
                if referencia.startswith(("#", "http", "mailto")):
                    continue
                self.assertTrue(os.path.isfile(os.path.join(RAIZ, referencia)), f"{archivo} -> {referencia}")


if __name__ == "__main__":
    unittest.main()
