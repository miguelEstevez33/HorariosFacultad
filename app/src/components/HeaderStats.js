// Componente: Estadísticas del encabezado y barras de progreso de carrera
(function (global) {
  const App = (global.App = global.App || {});
  App.components = App.components || {};

  const DEGREE_REQUIREMENTS = {
    ingenieria: { obligatorias: 36, creditos: 20 },
    analista: { obligatorias: 24, creditos: 4 }
  };

  function computeStats(materias, getEstado, cursosSeleccionados, evaluarHabilitacion) {
    let aprobadas = 0;
    let regulares = 0;
    let cursando = 0;
    let creditos = 0;
    let creditosNivel3 = 0;
    let habilitadasCount = 0;
    let obligatoriasIngAprobadas = 0; // 36 obligatorias de Ingeniería (1 a 36)
    let obligatoriasAnaAprobadas = 0; // 24 obligatorias de Analista (1 a 23 + Seminario 99)

    for (const m of materias) {
      const st = getEstado(m.id);
      if (st === "aprobado") {
        aprobadas++;
        if (m.electiva) {
          const cr = m.creditos || m.carga;
          creditos += cr;
          if (m.nivel === 3) {
            creditosNivel3 += cr;
          }
        } else {
          if (m.id !== "99") {
            obligatoriasIngAprobadas++;
          }
          if (m.nivel <= 3) {
            obligatoriasAnaAprobadas++;
          }
        }
      } else if (st === "regular") {
        regulares++;
      } else if (st === "cursando" || cursosSeleccionados[m.id]) {
        cursando++;
      }

      if (evaluarHabilitacion(m).habilitadaParaCursar) {
        habilitadasCount++;
      }
    }

    return {
      aprobadas,
      regulares,
      cursando,
      creditos,
      creditosNivel3,
      habilitadasCount,
      obligatoriasIngAprobadas,
      obligatoriasAnaAprobadas
    };
  }

  function calculateDegreeProgress(obligatoriasAprobadas, creditosAprobados, req) {
    const creditosCumplidos = Math.min(req.creditos, creditosAprobados);
    const totalUnidades = req.obligatorias + req.creditos;
    const unidadesActuales = obligatoriasAprobadas + creditosCumplidos;
    const pct = Math.min(100, Math.round((unidadesActuales / totalUnidades) * 1000) / 10);
    const isComplete = obligatoriasAprobadas >= req.obligatorias && creditosCumplidos >= req.creditos;

    return { creditosCumplidos, pct, isComplete };
  }

  function updateProgressCard({ pctId, barId, detailId, cardId, medalId }, { pct, isComplete }, detailText) {
    document.getElementById(pctId).textContent = `${pct}%`;
    document.getElementById(barId).style.width = `${pct}%`;
    document.getElementById(detailId).textContent = detailText;

    const card = document.getElementById(cardId);
    if (card && card.classList) {
      card.classList.toggle("is-completed", isComplete);
    }

    const medal = document.getElementById(medalId);
    if (medal) {
      medal.style.display = isComplete ? "inline-flex" : "none";
    }
  }

  function render() {
    const { MATERIAS } = App.data;
    const { getEstado, state } = App.store;
    const { evaluarHabilitacion } = App.correlativas;

    const stats = computeStats(MATERIAS, getEstado, state.cursosSeleccionados, evaluarHabilitacion);

    document.getElementById("stat-aprobadas").textContent = stats.aprobadas;
    document.getElementById("stat-regulares").textContent = stats.regulares;
    document.getElementById("stat-cursando").textContent = stats.cursando;
    document.getElementById("stat-creditos").textContent = `${stats.creditos} / ${DEGREE_REQUIREMENTS.ingenieria.creditos}`;
    document.getElementById("badge-habilitadas").textContent = stats.habilitadasCount;

    const btnKillHeader = document.getElementById("btn-kill-materia-header");
    if (btnKillHeader) {
      btnKillHeader.style.display = stats.cursando >= 2 ? "inline-flex" : "none";
    }

    const btnKillToolbar = document.getElementById("btn-kill-materia");
    if (btnKillToolbar) {
      btnKillToolbar.disabled = stats.cursando < 2;
    }

    const ing = calculateDegreeProgress(
      stats.obligatoriasIngAprobadas,
      stats.creditos,
      DEGREE_REQUIREMENTS.ingenieria
    );
    updateProgressCard(
      {
        pctId: "prog-ing-pct",
        barId: "prog-ing-bar",
        detailId: "prog-ing-detail",
        cardId: "progress-card-ing",
        medalId: "prog-ing-medal"
      },
      ing,
      `${stats.obligatoriasIngAprobadas} / ${DEGREE_REQUIREMENTS.ingenieria.obligatorias} obligatorias • ${ing.creditosCumplidos} / ${DEGREE_REQUIREMENTS.ingenieria.creditos} créditos electivas`
    );

    const ana = calculateDegreeProgress(
      stats.obligatoriasAnaAprobadas,
      stats.creditosNivel3,
      DEGREE_REQUIREMENTS.analista
    );
    updateProgressCard(
      {
        pctId: "prog-ana-pct",
        barId: "prog-ana-bar",
        detailId: "prog-ana-detail",
        cardId: "progress-card-ana",
        medalId: "prog-ana-medal"
      },
      ana,
      `${stats.obligatoriasAnaAprobadas} / ${DEGREE_REQUIREMENTS.analista.obligatorias} obligatorias (1° a 3° + Sem.) • ${ana.creditosCumplidos} / ${DEGREE_REQUIREMENTS.analista.creditos} cr. 3° nivel`
    );
  }

  App.components.HeaderStats = {
    render
  };
})(window);
