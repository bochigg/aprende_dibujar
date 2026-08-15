import '../models/dibujo.dart';
import 'catalogo_dibujos.dart';

List<Dibujo> get dibujosAnimales =>
    CatalogoDibujos.instance.porCategoria(CategoriaDibujo.animales);

List<Dibujo> get dibujosVehiculos =>
    CatalogoDibujos.instance.porCategoria(CategoriaDibujo.vehiculos);

List<Dibujo> get dibujosObjetos =>
    CatalogoDibujos.instance.porCategoria(CategoriaDibujo.objetos);

List<Dibujo> get dibujosEspacio =>
    CatalogoDibujos.instance.porCategoria(CategoriaDibujo.espacio);

List<Dibujo> get todosLosDibujos => CatalogoDibujos.instance.todos;
