"use client"

import { useState, useEffect } from "react"
import {
  getUtilisateurs,
  createUtilisateur,
  updateUtilisateur,
  deleteUtilisateur,
  verifyEmail,
  resendVerificationCode,
} from "../api/utilisateurs"
import {
  FaUser,
  FaEnvelope,
  FaPhone,
  FaPlus,
  FaEdit,
  FaTrash,
  FaUserCheck,
  FaUserTimes,
  FaUserClock,
  FaCheck,
  FaTimes,
  FaExclamationTriangle,
} from "react-icons/fa"
import { motion, AnimatePresence } from "framer-motion"
import "./utilisateur.css"

const Utilisateurs = () => {
  const [utilisateurs, setUtilisateurs] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [showModal, setShowModal] = useState(false)
  const [showEmailVerificationModal, setShowEmailVerificationModal] = useState(false)
  const [editId, setEditId] = useState(null)
  const [deleteConfirmId, setDeleteConfirmId] = useState(null)
  const [filterStatus, setFilterStatus] = useState("")
  const [sortBy, setSortBy] = useState("nom")
  const [sortOrder, setSortOrder] = useState("asc")
  const [searchQuery, setSearchQuery] = useState("")
  const [verificationCode, setVerificationCode] = useState("")
  const [currentEmail, setCurrentEmail] = useState("")

  // Système de notification
  const [notification, setNotification] = useState({
    show: false,
    type: "", // 'success', 'error', 'warning'
    message: "",
  })

  const [formData, setFormData] = useState({
    nom: "",
    prenom: "",
    email: "",
    numero_tel: "",
    statut: "actif",
    motDePasse: "",
  })

  const statuts = ["actif", "inactif", "en attente"]

  useEffect(() => {
    fetchUtilisateurs()
  }, [])

  // Fermer automatiquement la notification après 5 secondes
  useEffect(() => {
    if (notification.show) {
      const timer = setTimeout(() => {
        setNotification({ ...notification, show: false })
      }, 5000)

      return () => clearTimeout(timer)
    }
  }, [notification])

  const showNotification = (type, message) => {
    setNotification({
      show: true,
      type,
      message,
    })
  }

  const fetchUtilisateurs = async () => {
    setLoading(true)
    try {
      const response = await getUtilisateurs()
      const users = response.data ? response.data : response
      setUtilisateurs(Array.isArray(users) ? users : [])
      setError(null)
    } catch (err) {
      setError("Erreur lors de la récupération des utilisateurs")
      showNotification("error", "Erreur lors de la récupération des utilisateurs")
      console.error(err)
    } finally {
      setLoading(false)
    }
  }

  const handleInputChange = (e) => {
    const { name, value } = e.target
    setFormData((prev) => ({ ...prev, [name]: value }))
  }

  const validateEmail = (email) => {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
    return emailRegex.test(email)
  }

  const validatePhoneNumber = (phone) => {
    const phoneRegex = /^(\+216)?[2459]\d{7}$/
    return phoneRegex.test(phone)
  }

  const handleSubmit = async (e) => {
    e.preventDefault()

    // Validation des données
    if (!validateEmail(formData.email)) {
      showNotification("error", "Veuillez entrer une adresse email valide")
      return
    }

    if (!validatePhoneNumber(formData.numero_tel)) {
      showNotification("error", "Veuillez entrer un numéro de téléphone tunisien valide")
      return
    }

    setLoading(true)
    setError(null)

    try {
      const dataToSend = { ...formData }

      if (editId) {
        // Pour la mise à jour, on n'envoie pas le mot de passe
        delete dataToSend.motDePasse
        const response = await updateUtilisateur(editId, dataToSend)
        if (!response || !response.success) {
          throw new Error(response?.message || "Erreur lors de la mise à jour")
        }
        showNotification("success", `L'utilisateur ${dataToSend.prenom} ${dataToSend.nom} a été mis à jour avec succès`)
        await fetchUtilisateurs()
        resetForm()
      } else {
        // Pour la création, utiliser l'API correctement
        if (!dataToSend.motDePasse || dataToSend.motDePasse.length < 6) {
          showNotification("error", "Le mot de passe doit contenir au moins 6 caractères")
          setLoading(false)
          return
        }

        const response = await createUtilisateur(dataToSend)

        if (response.success !== false) {
          setCurrentEmail(dataToSend.email)
          setShowModal(false)
          setShowEmailVerificationModal(true)
          showNotification("success", "Utilisateur créé ! Un code de vérification a été envoyé par email.")
        } else {
          throw new Error(response.message || "Erreur lors de la création")
        }
      }
    } catch (err) {
      console.error("Erreur détaillée:", err)
      const errorMessage = err.message || (editId ? "Erreur lors de la mise à jour" : "Erreur lors de la création")
      setError(errorMessage)
      showNotification("error", errorMessage)
    } finally {
      setLoading(false)
    }
  }

  const handleEmailVerification = async () => {
    try {
      setLoading(true)
      const response = await verifyEmail(currentEmail, verificationCode)

      showNotification("success", "Email vérifié avec succès ! L'utilisateur est maintenant actif.")
      setShowEmailVerificationModal(false)
      setVerificationCode("")
      await fetchUtilisateurs()
      resetForm()
    } catch (err) {
      showNotification("error", err.response?.data?.message || err.message || "Erreur lors de la vérification")
    } finally {
      setLoading(false)
    }
  }

  const handleResendVerification = async () => {
    try {
      setLoading(true)
      const response = await resendVerificationCode(currentEmail)
      showNotification("success", "Un nouveau code de vérification a été envoyé")
    } catch (err) {
      showNotification("error", err.response?.data?.message || err.message || "Erreur lors de l'envoi du code")
    } finally {
      setLoading(false)
    }
  }

  const handleEdit = (utilisateur) => {
    setEditId(utilisateur._id)
    setFormData({
      nom: utilisateur.nom,
      prenom: utilisateur.prenom,
      email: utilisateur.email,
      numero_tel: utilisateur.numero_tel,
      statut: utilisateur.statut,
      motDePasse: "",
    })
    setShowModal(true)
  }

  const handleDelete = async (id) => {
    setLoading(true)
    try {
      const userToDelete = utilisateurs.find((user) => user._id === id)

      await deleteUtilisateur(id)
      await fetchUtilisateurs()
      setDeleteConfirmId(null)

      if (userToDelete) {
        showNotification(
          "success",
          `L'utilisateur ${userToDelete.prenom} ${userToDelete.nom} a été supprimé avec succès`,
        )
      } else {
        showNotification("success", "Utilisateur supprimé avec succès")
      }
    } catch (err) {
      setError("Erreur lors de la suppression")
      showNotification("error", "Erreur lors de la suppression de l'utilisateur")
    } finally {
      setLoading(false)
    }
  }

  const resetForm = () => {
    setFormData({
      nom: "",
      prenom: "",
      email: "",
      numero_tel: "",
      statut: "actif",
      motDePasse: "",
    })
    setEditId(null)
    setShowModal(false)
  }

  const toggleSort = (field) => {
    if (sortBy === field) {
      setSortOrder(sortOrder === "asc" ? "desc" : "asc")
    } else {
      setSortBy(field)
      setSortOrder("asc")
    }
  }

  // Filtrer et trier les utilisateurs
  const filteredUtilisateurs = utilisateurs
    .filter(
      (utilisateur) =>
        (filterStatus === "" || utilisateur.statut === filterStatus) &&
        (searchQuery === "" ||
          utilisateur.nom.toLowerCase().includes(searchQuery.toLowerCase()) ||
          utilisateur.prenom.toLowerCase().includes(searchQuery.toLowerCase()) ||
          utilisateur.email.toLowerCase().includes(searchQuery.toLowerCase()) ||
          utilisateur.numero_tel.toLowerCase().includes(searchQuery.toLowerCase())),
    )
    .sort((a, b) => {
      const aVal = a[sortBy]
      const bVal = b[sortBy]

      if (sortOrder === "asc") {
        return aVal > bVal ? 1 : -1
      } else {
        return aVal < bVal ? 1 : -1
      }
    })

  const getStatusIcon = (statut) => {
    switch (statut) {
      case "actif":
        return <FaUserCheck />
      case "inactif":
        return <FaUserTimes />
      case "en attente":
        return <FaUserClock />
      default:
        return <FaUser />
    }
  }

  const getStatusColor = (statut) => {
    switch (statut) {
      case "actif":
        return "status-active"
      case "inactif":
        return "status-inactive"
      case "en attente":
        return "status-pending"
      default:
        return ""
    }
  }

  const getNotificationIcon = (type) => {
    switch (type) {
      case "success":
        return <FaCheck />
      case "error":
        return <FaTimes />
      case "warning":
        return <FaExclamationTriangle />
      default:
        return null
    }
  }

  return (
    <div className="utilisateurs-container">
      {/* Notification toast */}
      <AnimatePresence>
        {notification.show && (
          <motion.div
            className={`notification ${notification.type}`}
            initial={{ opacity: 0, y: -50 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -50 }}
          >
            <div className="notification-icon">{getNotificationIcon(notification.type)}</div>
            <p>{notification.message}</p>
            <button className="close-notification" onClick={() => setNotification({ ...notification, show: false })}>
              &times;
            </button>
          </motion.div>
        )}
      </AnimatePresence>

      <div className="utilisateurs-header">
        <div className="utilisateurs-title">
          <h1>Gestion des Utilisateurs</h1>
          <p>Consultez, filtrez et gérez les utilisateurs du système</p>
        </div>
        <motion.button
          className="add-button"
          whileHover={{ scale: 1.05 }}
          whileTap={{ scale: 0.95 }}
          onClick={() => setShowModal(true)}
        >
          <FaPlus /> Ajouter un utilisateur
        </motion.button>
      </div>

      {error && <div className="error-message">{error}</div>}

      <div className="filter-container">
        <div className="search-container">
          <input
            type="text"
            placeholder="Rechercher par nom, email ou téléphone..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="search-input"
          />
        </div>

        <div className="filter-select">
          <label className="filter-label">Filtrer par statut:</label>
          <select value={filterStatus} onChange={(e) => setFilterStatus(e.target.value)}>
            <option value="">Tous les statuts</option>
            {statuts.map((statut) => (
              <option key={statut} value={statut}>
                {statut.charAt(0).toUpperCase() + statut.slice(1)}
              </option>
            ))}
          </select>
        </div>
      </div>
      <div className="utilisateurs-stats">
        <div className="stat-card">
          <div className="stat-icon">
            <FaUser />
          </div>
          <div className="stat-content">
            <h3>{utilisateurs.length}</h3>
            <p>Utilisateurs au total</p>
          </div>
        </div>
        <div className="stat-card">
          <div className="stat-icon">
            <FaUserCheck />
          </div>
          <div className="stat-content">
            <h3>{utilisateurs.filter((u) => u.statut === "actif").length}</h3>
            <p>Utilisateurs actifs</p>
          </div>
        </div>
        <div className="stat-card">
          <div className="stat-icon">
            <FaUserClock />
          </div>
          <div className="stat-content">
            <h3>{utilisateurs.filter((u) => u.statut === "en attente").length}</h3>
            <p>En attente</p>
          </div>
        </div>
      </div>

      {loading && <div className="loading-spinner"></div>}

      <div className="utilisateurs-table-container">
        <table className="utilisateurs-table">
          <thead>
            <tr>
              <th onClick={() => toggleSort("nom")} className={sortBy === "nom" ? `sorted-${sortOrder}` : ""}>
                Utilisateur
              </th>
              <th onClick={() => toggleSort("email")} className={sortBy === "email" ? `sorted-${sortOrder}` : ""}>
                Email
              </th>
              <th
                onClick={() => toggleSort("numero_tel")}
                className={sortBy === "numero_tel" ? `sorted-${sortOrder}` : ""}
              >
                Téléphone
              </th>
              <th onClick={() => toggleSort("statut")} className={sortBy === "statut" ? `sorted-${sortOrder}` : ""}>
                Statut
              </th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            <AnimatePresence>
              {filteredUtilisateurs.length > 0 ? (
                filteredUtilisateurs.map((utilisateur) => (
                  <motion.tr
                    key={utilisateur._id}
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.3 }}
                  >
                    <td>
                      <div className="user-cell">
                        <div className="user-avatar">
                          {utilisateur.prenom.charAt(0)}
                          {utilisateur.nom.charAt(0)}
                        </div>
                        <div className="user-info">
                          <span className="user-name">
                            {utilisateur.prenom} {utilisateur.nom}
                          </span>
                          <span className="user-email">{utilisateur.email}</span>
                        </div>
                      </div>
                    </td>
                    <td>
                      <div className="user-email">
                        <FaEnvelope /> {utilisateur.email}
                      </div>
                    </td>
                    <td>
                      <div className="user-cell">
                        <FaPhone /> {utilisateur.numero_tel}
                      </div>
                    </td>
                    <td>
                      <div className={`status-badge ${getStatusColor(utilisateur.statut)}`}>
                        {getStatusIcon(utilisateur.statut)}
                        {utilisateur.statut.charAt(0).toUpperCase() + utilisateur.statut.slice(1)}
                      </div>
                    </td>
                    <td>
                      <div className="action-buttons">
                        <button className="edit-button" onClick={() => handleEdit(utilisateur)}>
                          <FaEdit />
                        </button>

                        {deleteConfirmId === utilisateur._id ? (
                          <div className="delete-confirm">
                            <button className="confirm-yes" onClick={() => handleDelete(utilisateur._id)}>
                              Oui
                            </button>
                            <button className="confirm-no" onClick={() => setDeleteConfirmId(null)}>
                              Non
                            </button>
                          </div>
                        ) : (
                          <button className="delete-button" onClick={() => setDeleteConfirmId(utilisateur._id)}>
                            <FaTrash />
                          </button>
                        )}
                      </div>
                    </td>
                  </motion.tr>
                ))
              ) : (
                <tr>
                  <td colSpan={5} className="no-data">
                    {loading ? "Chargement..." : "Aucun utilisateur trouvé"}
                  </td>
                </tr>
              )}
            </AnimatePresence>
          </tbody>
        </table>
      </div>

      {/* Modal pour ajouter/modifier un utilisateur */}
      {showModal && (
        <div className="modal-overlay">
          <motion.div
            className="modal"
            initial={{ scale: 0.8, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0.8, opacity: 0 }}
          >
            <div className="modal-header">
              <h2>{editId ? "Modifier l'utilisateur" : "Ajouter un utilisateur"}</h2>
              <button className="close-button" onClick={resetForm}>
                &times;
              </button>
            </div>
            <form onSubmit={handleSubmit}>
              <div className="form-row">
                <div className="form-group">
                  <label>Prénom:</label>
                  <input type="text" name="prenom" value={formData.prenom} onChange={handleInputChange} required />
                </div>
                <div className="form-group">
                  <label>Nom:</label>
                  <input type="text" name="nom" value={formData.nom} onChange={handleInputChange} required />
                </div>
              </div>
              <div className="form-group">
                <label>Email:</label>
                <input type="email" name="email" value={formData.email} onChange={handleInputChange} required />
              </div>
              <div className="form-group">
                <label>Téléphone:</label>
                <input
                  type="tel"
                  name="numero_tel"
                  value={formData.numero_tel}
                  onChange={handleInputChange}
                  placeholder="+216XXXXXXXX"
                  required
                />
              </div>

              {editId && (
                <div className="form-group">
                  <label>Statut:</label>
                  <select name="statut" value={formData.statut} onChange={handleInputChange} required>
                    {statuts.map((statut) => (
                      <option key={statut} value={statut}>
                        {statut.charAt(0).toUpperCase() + statut.slice(1)}
                      </option>
                    ))}
                  </select>
                </div>
              )}

              {!editId && (
                <div className="form-group">
                  <label>Mot de passe:</label>
                  <input
                    type="password"
                    name="motDePasse"
                    value={formData.motDePasse}
                    onChange={handleInputChange}
                    required
                    minLength={6}
                    placeholder="Minimum 6 caractères"
                  />
                </div>
              )}

              <div className="form-buttons">
                <button type="button" className="cancel-button" onClick={resetForm}>
                  Annuler
                </button>
                <button type="submit" className="submit-button" disabled={loading}>
                  {loading ? "Chargement..." : editId ? "Mettre à jour" : "Ajouter"}
                </button>
              </div>
            </form>
          </motion.div>
        </div>
      )}

      {/* Modal pour la vérification d'email */}
      {showEmailVerificationModal && (
        <div className="modal-overlay">
          <motion.div
            className="modal"
            initial={{ scale: 0.8, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0.8, opacity: 0 }}
          >
            <div className="modal-header">
              <h2>Vérification de l'email</h2>
              <button className="close-button" onClick={() => setShowEmailVerificationModal(false)}>
                &times;
              </button>
            </div>
            <div className="verification-content">
              <p>
                Un code de vérification a été envoyé à <strong>{currentEmail}</strong>
              </p>
              <p>Veuillez entrer le code à 6 chiffres pour activer le compte.</p>

              <div className="form-group">
                <label>Code de vérification:</label>
                <input
                  type="text"
                  value={verificationCode}
                  onChange={(e) => setVerificationCode(e.target.value)}
                  placeholder="123456"
                  maxLength={6}
                  pattern="\d{6}"
                />
              </div>

              <div className="form-buttons">
                <button type="button" className="cancel-button" onClick={handleResendVerification} disabled={loading}>
                  Renvoyer le code
                </button>
                <button
                  className="submit-button"
                  onClick={handleEmailVerification}
                  disabled={loading || verificationCode.length !== 6}
                >
                  {loading ? "Vérification..." : "Vérifier"}
                </button>
              </div>
            </div>
          </motion.div>
        </div>
      )}
    </div>
  )
}

export default Utilisateurs
