"use client"

import { useState, useEffect } from "react"
import { FaBus, FaTimes } from "react-icons/fa"
import { updateBus } from "../../api/bus"

const EditBusForm = ({ bus, onSuccess, onCancel, stations }) => {
  const [formData, setFormData] = useState({
    numero: "",
    matricule: "", // Ajouté pour référence
    capacite: 10,
    type: "grand bus",
    statut: "disponible",
    station_depart: "",
    station_arrivee: "",
    // Nous n'allons pas modifier le trajet directement dans ce formulaire
    // Il sera géré par BusTrajetManager
  })

  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const [validationErrors, setValidationErrors] = useState({})
  const [submitSuccess, setSubmitSuccess] = useState(false)

  // Remplir le formulaire avec les données du bus au chargement
  useEffect(() => {
    if (bus) {
      setFormData({
        numero: bus.numero || "",
        matricule: bus.matricule || "", // Ajouté pour référence
        capacite: bus.capacite || 10,
        type: bus.type || "grand bus",
        statut: bus.statut || "disponible",
        station_depart: bus.station_depart?._id || bus.station_depart || "",
        station_arrivee: bus.station_arrivee?._id || bus.station_arrivee || "",
      })
    }
  }, [bus])

  const handleChange = (e) => {
    const { name, value } = e.target
    setFormData((prev) => ({
      ...prev,
      [name]: name === "capacite" ? Number.parseInt(value) || 10 : value,
    }))

    // Effacer l'erreur de validation pour ce champ
    if (validationErrors[name]) {
      setValidationErrors((prev) => ({
        ...prev,
        [name]: null,
      }))
    }
  }

  const validateForm = () => {
    const errors = {}

    // Validation du numéro
    if (!formData.numero.trim()) {
      errors.numero = "Le numéro du bus est obligatoire"
    }

    // Validation de la capacité (minimum 10)
    if (formData.capacite < 10) {
      errors.capacite = "La capacité doit être d'au moins 10 passagers"
    }

    // Validation des stations (obligatoires)
    if (!formData.station_depart) {
      errors.station_depart = "La station de départ est obligatoire"
    }

    if (!formData.station_arrivee) {
      errors.station_arrivee = "La station d'arrivée est obligatoire"
    }

    setValidationErrors(errors)
    return Object.keys(errors).length === 0
  }

  const handleSubmit = async (e) => {
    e.preventDefault()

    // Valider le formulaire
    if (!validateForm()) {
      return
    }

    setLoading(true)
    setError(null)

    try {
      // Préparer les données pour la mise à jour du bus
      // Nous ne touchons pas au trajet ici, il est géré séparément
      const busDataToSubmit = {
        ...formData,
        capacite: Number.parseInt(formData.capacite),
      }

      console.log("Données à mettre à jour:", busDataToSubmit)

      // Appel à l'API pour mettre à jour le bus
      const updatedBus = await updateBus(bus._id, busDataToSubmit)

      // Notification de succès et retour à la liste
      setSubmitSuccess(true)
      setTimeout(() => {
        onSuccess(updatedBus)
      }, 1500)
    } catch (err) {
      console.error("Erreur lors de la mise à jour du bus:", err)

      // Améliorer le message d'erreur
      let errorMessage = err.message
      if (err.isAxiosError && !err.response) {
        errorMessage = "Impossible de se connecter au serveur. Vérifiez votre connexion internet."
      }

      setError(errorMessage || "Une erreur est survenue lors de la mise à jour du bus")
    } finally {
      setLoading(false)
    }
  }

  // Gérer le changement des stations de départ ou d'arrivée
  const handleStationChange = (e) => {
    const { name, value } = e.target
    setFormData((prev) => ({
      ...prev,
      [name]: value,
    }))
  }

  return (
    <div className="modal-container" style={{ width: "100%" }}>
      <div className="modal-header" style={{ width: "100%" }}>
        <h2>
          <FaBus className="icon" />
          Modifier le bus {bus?.numero} ({bus?.matricule})
        </h2>
        <button className="close-button" onClick={onCancel}>
          <FaTimes />
        </button>
      </div>

      <form onSubmit={handleSubmit} style={{ width: "100%" }}>
        <div className="modal-body" style={{ width: "100%" }}>
          {error && <div className="error-message">{error}</div>}
          {submitSuccess && (
            <div
              className="success-message"
              style={{
                backgroundColor: "#e8f5e9",
                color: "#2e7d32",
                padding: "1rem",
                borderRadius: "0.375rem",
                marginBottom: "1.5rem",
                borderLeft: "4px solid #4caf50",
                display: "flex",
                alignItems: "center",
                gap: "0.5rem",
              }}
            >
              <span style={{ fontSize: "1.2rem" }}>✓</span>
              <span>Bus mis à jour avec succès! Redirection...</span>
            </div>
          )}

          <div className="form-row">
            <div className="form-group">
              <label htmlFor="numero">Numéro *</label>
              <input
                type="text"
                id="numero"
                name="numero"
                value={formData.numero}
                onChange={handleChange}
                className={validationErrors.numero ? "error-input" : ""}
                required
              />
              {validationErrors.numero && <div className="field-error">{validationErrors.numero}</div>}
              <div className="form-hint">Numéro d'identification du bus</div>
            </div>

            <div className="form-group">
              <label htmlFor="matricule">Matricule (non modifiable)</label>
              <input type="text" id="matricule" value={bus?.matricule || ""} disabled className="disabled-input" />
              <div className="form-hint">Le matricule ne peut pas être modifié</div>
            </div>
          </div>

          <div className="form-row">
            <div className="form-group">
              <label htmlFor="capacite">Capacité *</label>
              <input
                type="number"
                id="capacite"
                name="capacite"
                value={formData.capacite}
                onChange={handleChange}
                className={validationErrors.capacite ? "error-input" : ""}
                min="10"
                required
              />
              {validationErrors.capacite && <div className="field-error">{validationErrors.capacite}</div>}
              <div className="form-hint">Nombre minimum de passagers: 10</div>
            </div>

            <div className="form-group">
              <label htmlFor="type">Type *</label>
              <select id="type" name="type" value={formData.type} onChange={handleChange} required>
                <option value="grand bus">Grand bus</option>
                <option value="mini bus">Mini bus</option>
                <option value="bus articulé">Bus articulé</option>
              </select>
            </div>

            <div className="form-group">
              <label htmlFor="statut">Statut</label>
              <select id="statut" name="statut" value={formData.statut} onChange={handleChange}>
                <option value="disponible">Disponible</option>
                <option value="en maintenance">En maintenance</option>
                <option value="hors service">Hors service</option>
              </select>
            </div>
          </div>

          <div className="form-row">
            <div className="form-group">
              <label htmlFor="station_depart">Station de départ *</label>
              <select
                id="station_depart"
                name="station_depart"
                value={formData.station_depart}
                onChange={handleStationChange}
                className={validationErrors.station_depart ? "error-input" : ""}
                required
              >
                <option value="">Sélectionner une station</option>
                {stations &&
                  stations.map((station) => (
                    <option key={station._id} value={station._id}>
                      {station.nom} ({station.code})
                    </option>
                  ))}
              </select>
              {validationErrors.station_depart && <div className="field-error">{validationErrors.station_depart}</div>}
            </div>

            <div className="form-group">
              <label htmlFor="station_arrivee">Station d'arrivée *</label>
              <select
                id="station_arrivee"
                name="station_arrivee"
                value={formData.station_arrivee}
                onChange={handleStationChange}
                className={validationErrors.station_arrivee ? "error-input" : ""}
                required
              >
                <option value="">Sélectionner une station</option>
                {stations &&
                  stations.map((station) => (
                    <option key={station._id} value={station._id}>
                      {station.nom} ({station.code})
                    </option>
                  ))}
              </select>
              {validationErrors.station_arrivee && (
                <div className="field-error">{validationErrors.station_arrivee}</div>
              )}
            </div>
          </div>

          {/* Information sur la gestion du trajet */}
          <div className="form-section">
            <div className="info-message trajet-info">
              <p>
                <strong>Note:</strong> La gestion du trajet (ajout/suppression de stations) doit se faire via le
                gestionnaire de trajet accessible depuis la liste des bus.
              </p>
              <p>
                Ce formulaire permet uniquement de modifier les informations de base du bus et les stations de départ et
                d'arrivée.
              </p>
            </div>

            {bus?.trajet && bus.trajet.length > 0 && (
              <div className="form-row">
                <div className="form-group full-width">
                  <label>Trajet actuel (lecture seule)</label>
                  <div className="trajet-preview readonly">
                    <ol className="trajet-list numbered">
                      {bus.trajet.map((station, index) => (
                        <li
                          key={index}
                          className={`trajet-station ${index === 0 ? "depart" : index === bus.trajet.length - 1 ? "arrivee" : "intermediaire"}`}
                        >
                          <span className="station-info">
                            {station.nom} ({station.code})
                          </span>
                          {index < bus.trajet.length - 1 && <span className="trajet-arrow">→</span>}
                        </li>
                      ))}
                    </ol>
                  </div>
                </div>
              </div>
            )}
          </div>
        </div>

        <div className="modal-footer">
          <button
            type="button"
            className="cancel-button"
            onClick={onCancel}
            style={{
              fontSize: "1rem",
              padding: "0.75rem 1.5rem",
            }}
          >
            Annuler
          </button>
          <button
            type="submit"
            className="submit-button"
            disabled={loading}
            style={{
              backgroundColor: "#38a169",
              color: "white",
              padding: "0.75rem 1.5rem",
              borderRadius: "0.375rem",
              fontWeight: "600",
              fontSize: "1rem",
              boxShadow: "0 4px 6px -1px rgba(0, 0, 0, 0.1)",
              minWidth: "180px",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              gap: "0.5rem",
              transform: "translateY(0)",
              transition: "all 0.3s ease",
            }}
            onMouseOver={(e) => {
              e.currentTarget.style.transform = "translateY(-3px)"
              e.currentTarget.style.boxShadow =
                "0 10px 15px -3px rgba(0, 0, 0, 0.1), 0 4px 6px -2px rgba(0, 0, 0, 0.05)"
            }}
            onMouseOut={(e) => {
              e.currentTarget.style.transform = "translateY(0)"
              e.currentTarget.style.boxShadow = "0 4px 6px -1px rgba(0, 0, 0, 0.1)"
            }}
          >
            {loading ? (
              <>
                <span className="loading-spinner-small" style={{ width: "20px", height: "20px" }}></span>
                <span>Mise à jour en cours...</span>
              </>
            ) : (
              <>
                <FaBus style={{ fontSize: "1.2rem" }} />
                <span>Mettre à jour</span>
              </>
            )}
          </button>
        </div>
      </form>
    </div>
  )
}

export default EditBusForm
