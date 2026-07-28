class LegacyArticulo {
  final int idArticulo;
  final String descripcion;
  final String marca;
  final String modelo;
  final String noSerie;
  final String noInterno;
  final String familia;
  final String subFamilia;
  final String estatus;
  final String empresa;
  final String proveedor;
  final String noFactura;
  final String precio;
  final String moneda;
  final String finGarantia;
  final String fechaAlta;
  final String fechaBaja;
  final String observaciones;
  final String? folioResguardoActivo;

  LegacyArticulo({
    required this.idArticulo,
    required this.descripcion,
    required this.marca,
    required this.modelo,
    required this.noSerie,
    required this.noInterno,
    required this.familia,
    required this.subFamilia,
    required this.estatus,
    required this.empresa,
    required this.proveedor,
    required this.noFactura,
    required this.precio,
    required this.moneda,
    required this.finGarantia,
    required this.fechaAlta,
    this.fechaBaja = '',
    required this.observaciones,
    this.folioResguardoActivo,
  });

  factory LegacyArticulo.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return LegacyArticulo(
      idArticulo: _intValue(data['idArticulo']),
      descripcion: _str(data['descripcion']),
      marca: _str(data['marca']),
      modelo: _str(data['modelo']),
      noSerie: _str(data['noSerie']),
      noInterno: _str(data['noInterno']),
      familia: _str(data['familia']),
      subFamilia: _str(data['subFamilia']),
      estatus: _str(data['estatus']),
      empresa: _str(data['empresa']),
      proveedor: _str(data['proveedor']),
      noFactura: _str(data['noFactura']),
      precio: _str(data['precio']),
      moneda: _str(data['moneda']),
      finGarantia: _str(data['finGarantia']),
      fechaAlta: _str(data['fechaAlta']),
      fechaBaja: _str(data['fechaBaja']),
      observaciones: _str(data['observaciones']),
      folioResguardoActivo: data['folioResguardoActivo']?.toString(),
    );
  }

  Map<String, dynamic> toGlpiMap() => {
    'name': noSerie.isNotEmpty ? noSerie : descripcion,
    'serial': noSerie,
    'otherserial': noInterno.isNotEmpty ? noInterno : '$idArticulo',
    'comment': 'Migrado de ICS_System (Art #$idArticulo)\n'
        'Descripcion: $descripcion\n'
        'Marca: $marca\nModelo: $modelo\n'
        'Familia: $familia / $subFamilia\n'
        'Empresa: $empresa\nProveedor: $proveedor\n'
        'Factura: $noFactura\nPrecio: $precio $moneda\n'
        'FinGarantia: $finGarantia\nObservaciones: $observaciones\n'
        'FolioResguardoActivo: ${folioResguardoActivo ?? "Ninguno"}',
  };
}

class LegacyResguardo {
  final String folioResguardo;
  final String claveEmpresa;
  final String empresaPlaza;
  final String claveEmpleado;
  final String nombreEmpleado;
  final String departamento;
  final String puesto;
  final String fechaResguardo;
  final String tipoMovimiento;
  final String estatus;
  final String fechaDevolucion;
  final String tipoPrestamo;
  final String observaciones;
  final String userAlta;
  final String fechaAlta;
  final bool tieneArchivo;
  final String voBo;

  LegacyResguardo({
    required this.folioResguardo,
    required this.claveEmpresa,
    this.empresaPlaza = '',
    required this.claveEmpleado,
    this.nombreEmpleado = '',
    this.departamento = '',
    this.puesto = '',
    required this.fechaResguardo,
    required this.tipoMovimiento,
    required this.estatus,
    this.fechaDevolucion = '',
    this.tipoPrestamo = '',
    this.observaciones = '',
    this.userAlta = '',
    this.fechaAlta = '',
    this.tieneArchivo = false,
    this.voBo = '',
  });

  factory LegacyResguardo.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return LegacyResguardo(
      folioResguardo: _str(data['folioResguardo']),
      claveEmpresa: _str(data['claveEmpresa']),
      empresaPlaza: _str(data['empresaPlaza']),
      claveEmpleado: _str(data['claveEmpleado']),
      nombreEmpleado: _str(data['nombreEmpleado']),
      departamento: _str(data['departamento']),
      puesto: _str(data['puesto']),
      fechaResguardo: _str(data['fechaResguardo']),
      tipoMovimiento: _str(data['tipoMovimiento']),
      estatus: _str(data['estatus']),
      fechaDevolucion: _str(data['fechaDevolucion']),
      tipoPrestamo: _str(data['tipoPrestamo']),
      observaciones: _str(data['observaciones']),
      userAlta: _str(data['userAlta'] ?? data['usrAlta']),
      fechaAlta: _str(data['fechaAlta']),
      tieneArchivo: data['tieneArchivo'] == true,
      voBo: _str(data['voBo']),
    );
  }
}

class LegacyResguardoDetalle {
  final int idDetalleResguardo;
  final String descripcion;
  final String noSerie;
  final String noInterno;
  final int cantidad;
  final String estatus;
  final String ubicacion;
  final String fechaDevolucion;
  final String observaciones;

  LegacyResguardoDetalle({
    required this.idDetalleResguardo,
    required this.descripcion,
    required this.noSerie,
    this.noInterno = '',
    required this.cantidad,
    required this.estatus,
    this.ubicacion = '',
    this.fechaDevolucion = '',
    this.observaciones = '',
  });

  factory LegacyResguardoDetalle.fromJson(Map<String, dynamic> json) {
    return LegacyResguardoDetalle(
      idDetalleResguardo: _intValue(json['idDetalleResguardo']),
      descripcion: _str(json['descripcion']),
      noSerie: _str(json['noSerie']),
      noInterno: _str(json['noInterno']),
      cantidad: _intValue(json['cantidad']),
      estatus: _str(json['estatus']),
      ubicacion: _str(json['ubicacion']),
      fechaDevolucion: _str(json['fechaDevolucion']),
      observaciones: _str(json['observaciones']),
    );
  }
}

class LegacyEmpleado {
  final String claveEmpresa;
  final String claveEmpleado;
  final String nombre;
  final String puesto;
  final String departamento;
  final String division;
  final String centroCosto;
  final String indicador;

  LegacyEmpleado({
    required this.claveEmpresa,
    required this.claveEmpleado,
    required this.nombre,
    this.puesto = '',
    this.departamento = '',
    this.division = '',
    this.centroCosto = '',
    this.indicador = '',
  });

  factory LegacyEmpleado.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return LegacyEmpleado(
      claveEmpresa: _str(data['claveEmpresa']),
      claveEmpleado: _str(data['claveEmpleado']),
      nombre: _str(data['nombre']),
      puesto: _str(data['puesto']),
      departamento: _str(data['departamento']),
      division: _str(data['division']),
      centroCosto: _str(data['centroCosto']),
      indicador: _str(data['indicador']),
    );
  }
}

class LegacyFactura {
  final int idFactura;
  final String noFactura;
  final String razonSocial;
  final String fechaFactura;
  final String ordenCompra;
  final String empresaPlaza;
  final bool tieneFacturaArchivo;
  final bool tieneXMLArchivo;
  final bool tieneOCArchivo;

  LegacyFactura({
    required this.idFactura,
    required this.noFactura,
    this.razonSocial = '',
    this.fechaFactura = '',
    this.ordenCompra = '',
    this.empresaPlaza = '',
    this.tieneFacturaArchivo = false,
    this.tieneXMLArchivo = false,
    this.tieneOCArchivo = false,
  });

  factory LegacyFactura.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return LegacyFactura(
      idFactura: _intValue(data['idFactura']),
      noFactura: _str(data['noFactura']),
      razonSocial: _str(data['razonSocial']),
      fechaFactura: _str(data['fechaFactura']),
      ordenCompra: _str(data['ordenCompra']),
      empresaPlaza: _str(data['empresaPlaza']),
      tieneFacturaArchivo: data['tieneFacturaArchivo'] == true,
      tieneXMLArchivo: data['tieneXMLArchivo'] == true,
      tieneOCArchivo: data['tieneOCArchivo'] == true,
    );
  }
}

class LegacyCatalogoItem {
  final int id;
  final String nombre;

  LegacyCatalogoItem({required this.id, required this.nombre});

  factory LegacyCatalogoItem.fromJson(dynamic json) {
    if (json is Map) {
      return LegacyCatalogoItem(
        id: _intValue(json['id'] ?? json['idMarca'] ?? json['idFamilia'] ?? json['idSubFamilia'] ?? json['idProveedor'] ?? json['idUbicacion'] ?? json['idPlaza']),
        nombre: _str(json['nombre'] ?? json['marca'] ?? json['familia'] ?? json['subFamilia'] ?? json['razonSocial'] ?? json['ubicacion'] ?? json['plaza']),
      );
    }
    return LegacyCatalogoItem(id: 0, nombre: '');
  }
}

class LegacyEmpresa {
  final String claveEmpresa;
  final String nombre;
  final String empresaPlaza;

  LegacyEmpresa({
    required this.claveEmpresa,
    required this.nombre,
    this.empresaPlaza = '',
  });

  factory LegacyEmpresa.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    return LegacyEmpresa(
      claveEmpresa: _str(data['claveEmpresa']),
      nombre: _str(data['nombre']),
      empresaPlaza: _str(data['empresaPlaza']),
    );
  }
}

int _intValue(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  return int.tryParse(v.toString()) ?? 0;
}

String _str(dynamic v) => v?.toString() ?? '';
