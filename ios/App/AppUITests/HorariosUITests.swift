import XCTest

final class HorariosUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func tab(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", name)).firstMatch
    }

    private func openTab(_ app: XCUIApplication, _ name: String) {
        let button = tab(app, name)
        XCTAssertTrue(button.waitForExistence(timeout: 20), "No se encontró la pestaña \(name)")
        button.tap()
    }

    func testLaunchAndNavigation() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 30))
        XCTAssertTrue(tab(app, "Alumno").waitForExistence(timeout: 20))
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] %@", "Buscar materia")).firstMatch.waitForExistence(timeout: 15))
        openTab(app, "Cursado")
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] %@", "Filtrar materia")).firstMatch.waitForExistence(timeout: 15))
        openTab(app, "Correlativas")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Seleccionar materia")).firstMatch.waitForExistence(timeout: 15))
        openTab(app, "Alumno")
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] %@", "Buscar materia")).firstMatch.waitForExistence(timeout: 15))
    }
    private func field(_ app: XCUIApplication, _ placeholder: String) -> XCUIElement {
        app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] %@", placeholder)).firstMatch
    }

    private func search(_ app: XCUIApplication, _ placeholder: String, _ query: String) {
        let input = field(app, placeholder)
        XCTAssertTrue(input.waitForExistence(timeout: 20))
        input.tap()
        input.typeText(query)
        XCTAssertEqual(input.value as? String, query, "El buscador no recibió el texto esperado")
        let done = app.buttons.matching(NSPredicate(format: "label == %@", "Done")).firstMatch
        if done.exists && done.isHittable { done.tap() }
        let subject = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Geometr")).firstMatch
        for _ in 0..<4 {
            if subject.exists { break }
            app.swipeUp()
        }
        XCTAssertTrue(subject.waitForExistence(timeout: 20), "La materia no apareció tras filtrar por \(query). Jerarquía: \(app.debugDescription)")
        if placeholder == "Buscar materia" && app.keyboards.firstMatch.exists && subject.isHittable {
            subject.tap()
        }
    }

    private func tapVisible(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 {
            if element.exists { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.waitForExistence(timeout: 20), "No se encontró el control: \(element). Jerarquía: \(app.debugDescription)")
        for _ in 0..<8 {
            if element.isHittable { break }
            app.swipeUp()
        }
        for _ in 0..<8 {
            if element.isHittable { break }
            app.swipeDown()
        }
        XCTAssertTrue(element.isHittable, "El control no es accesible mediante toque: \(element.debugDescription)")
        element.tap()
    }

    private func toggleControl(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        let predicate = NSPredicate(format: "label == %@", label)
        let toggle = app.switches.matching(predicate).firstMatch
        if toggle.exists { return toggle }
        let button = app.buttons.matching(predicate).firstMatch
        if button.exists { return button }
        return toggle
    }

    private func progress(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "/ 36 obligatorias")).firstMatch
    }

    private func approvedCount(_ app: XCUIApplication) throws -> Int {
        let element = progress(app)
        XCTAssertTrue(element.waitForExistence(timeout: 20))
        return try XCTUnwrap(Int(element.label.split(separator: "/")[0].trimmingCharacters(in: .whitespacesAndNewlines)))
    }

    private func expectProgress(_ app: XCUIApplication, _ count: Int) {
        let element = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(count) / 36 obligatorias")).firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 20), "El progreso no refleja \(count) materias aprobadas")
    }

    private func recordEvidence(_ app: XCUIApplication, _ name: String) {
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
        print("UI DIAGNOSTIC \(name):\n\(app.debugDescription)")
    }

    private func expectSelected(_ app: XCUIApplication, _ label: String) {
        let predicate = NSPredicate { _, _ in
            let element = self.toggleControl(app, label)
            return element.exists && (element.value as? String == "1" || element.isSelected)
        }
        let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 15)
        if result != .completed { recordEvidence(app, "estado-" + label) }
        XCTAssertEqual(result, .completed, "No quedó seleccionado: \(label)")
    }

    func testSubjectStatusAndPersistence() throws {
        let app = XCUIApplication()
        app.launch()
        openTab(app, "Alumno")
        search(app, "Buscar materia", "Geometr")
        // Regular elimina una comisión previa y garantiza que no esté aprobada.
        let regularLabel = "Regular - Materia 2"
        tapVisible(toggleControl(app, regularLabel), in: app)
        expectSelected(app, regularLabel)
        let baseline = try approvedCount(app)
        let approvedLabel = "Aprobado - Materia 2"
        tapVisible(toggleControl(app, approvedLabel), in: app)
        expectProgress(app, baseline + 1)
        expectSelected(app, approvedLabel)
        app.terminate()
        app.launch()
        expectProgress(app, baseline + 1)
        search(app, "Buscar materia", "Geometr")
        expectSelected(app, approvedLabel)
        tapVisible(toggleControl(app, "Sin cursar - Materia 2"), in: app)
        expectProgress(app, baseline)
        expectSelected(app, "Sin cursar - Materia 2")
    }

    func testScheduleEnrollmentAndExport() {
        let app = XCUIApplication()
        app.launch()
        openTab(app, "Alumno")
        search(app, "Buscar materia", "Geometr")
        tapVisible(toggleControl(app, "Sin cursar - Materia 2"), in: app)
        // Reiniciar la vista para eliminar el filtro y volver al inicio.
        app.terminate()
        app.launch()
        openTab(app, "Cursado")
        search(app, "Filtrar materia", "Geometr")
        let subject = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@ AND label CONTAINS[c] %@", "Seleccionar", "Geometr")).firstMatch
        tapVisible(subject, in: app)
        let remove = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Quitar ")).firstMatch
        if remove.exists { tapVisible(remove, in: app) }
        let commission = toggleControl(app, "Comisión 1K1 Anual")
        tapVisible(commission, in: app)
        XCTAssertTrue(remove.waitForExistence(timeout: 20), "La comisión no quedó inscripta")
        let export = app.buttons.matching(NSPredicate(format: "label == %@", "Exportar horario")).firstMatch
        XCTAssertTrue(export.waitForExistence(timeout: 20))
        XCTAssertTrue(export.isEnabled)
        tapVisible(export, in: app)
        // Buscar una acción del menú nativo en español o inglés.
        let nativeAction = app.descendants(matching: .any).matching(NSPredicate(format: "label IN[c] %@", ["Copy", "Copiar", "Save to Files", "Guardar en Archivos", "Save Image", "Guardar imagen", "AirDrop"])).firstMatch
        let found = nativeAction.waitForExistence(timeout: 30)
        recordEvidence(app, "resultado-exportacion")
        XCTAssertTrue(found, "No se detectó una acción del menú de compartir. Revisar UI DIAGNOSTIC y captura; alertas: \(app.alerts.debugDescription)")
    }

    // El botón está en el encabezado; no desplazarse primero hacia abajo.
    private func openSyncModal(_ app: XCUIApplication) {
        let sync = app.buttons.matching(NSPredicate(format: "label == %@", "Sincronizar")).firstMatch
        XCTAssertTrue(sync.waitForExistence(timeout: 20), "No se encontró Sincronizar")
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.30))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.82))
        for _ in 0..<20 {
            if sync.isHittable { break }
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        guard sync.isHittable else {
            recordEvidence(app, "sync-encabezado-no-visible")
            XCTFail("Sincronizar sigue fuera de pantalla: \(sync.debugDescription)")
            return
        }
        sync.tap()
    }

    // Se ejecuta al final de la suite; utiliza exclusivamente el servidor de CI.
    func testZSyncRoundTrip() {
        let app = XCUIApplication()
        app.launch()
        openSyncModal(app)
        let input = field(app, "192.168.1.X:3456")
        XCTAssertTrue(input.waitForExistence(timeout: 20), "No aparece la dirección del servidor")
        // El modal intenta conectarse automáticamente a la dirección anterior.
        let connecting = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Conectando...")).firstMatch
        if connecting.exists {
            let finished = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: connecting)
            XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 40), .completed)
        }
        let address = "http://127.0.0.1:3456"
        input.tap()
        // El cursor puede quedar al principio: borrar hacia atrás no alcanza.
        if let old = input.value as? String, !old.isEmpty, old != input.placeholderValue {
            let selectAll = app.descendants(matching: .any).matching(
                NSPredicate(format: "label IN[c] %@", ["Select All", "Seleccionar todo"])
            ).firstMatch
            input.press(forDuration: 1.2)
            if !selectAll.waitForExistence(timeout: 3) {
                input.doubleTap()
            }
            if selectAll.waitForExistence(timeout: 3) && selectAll.isHittable {
                selectAll.tap()
                input.typeText(XCUIKeyboardKey.delete.rawValue)
            } else {
                // Alternativa: tocar el extremo derecho y borrar el texto.
                input.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
                input.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
            }
        }
        let remaining = input.value as? String ?? ""
        if !remaining.isEmpty && remaining != input.placeholderValue {
            recordEvidence(app, "sync-direccion-no-vacia")
            XCTFail("No se pudo limpiar la dirección anterior: \(remaining)")
            return
        }
        input.typeText(address)
        XCTAssertEqual(input.value as? String, address, "La dirección del servidor no coincide")
        let done = app.buttons.matching(NSPredicate(format: "label IN[c] %@", ["Done", "Listo"])).firstMatch
        if done.exists && done.isHittable { done.tap() }
        let connect = app.buttons.matching(NSPredicate(format: "label == %@", "Conectar")).firstMatch
        tapVisible(connect, in: app)
        let connected = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Conexión exitosa")).firstMatch
        if !connected.waitForExistence(timeout: 40) {
            recordEvidence(app, "sync-conexion")
            XCTFail("No se pudo conectar al servidor de CI")
            return
        }
        let pull = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Traer de la PC")).firstMatch
        tapVisible(pull, in: app)
        let pulled = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Sincronización completada")).firstMatch
        if !pulled.waitForExistence(timeout: 40) {
            recordEvidence(app, "sync-descarga")
            XCTFail("No se descargaron los datos de prueba")
            return
        }
        let close = app.buttons.matching(NSPredicate(format: "label == %@", "Cerrar")).firstMatch
        tapVisible(close, in: app)
        app.terminate()
        app.launch()
        openTab(app, "Alumno")
        expectProgress(app, 1)
        search(app, "Buscar materia", "Geometr")
        expectSelected(app, "Aprobado - Materia 2")
        tapVisible(toggleControl(app, "Regular - Materia 2"), in: app)
        expectProgress(app, 0)
        expectSelected(app, "Regular - Materia 2")
        // Reiniciar la vista para volver al encabezado.
        app.terminate()
        app.launch()
        openSyncModal(app)
        let push = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Enviar del Celular")).firstMatch
        tapVisible(push, in: app)
        let pushed = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Datos enviados a la PC")).firstMatch
        if !pushed.waitForExistence(timeout: 40) {
            recordEvidence(app, "sync-envio")
            XCTFail("No se confirmó el envío de datos")
            return
        }
        recordEvidence(app, "sync-exitosa")
    }
}
