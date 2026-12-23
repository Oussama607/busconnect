"use client"

import { useState } from "react"
import AddBusForm from "./AddBusForm"
import EditBusForm from "./EditBusForm"
import BusErrorHandler from "./BusErrorHandler"

const BusFormWrapper = ({ mode, bus, stations, onSubmit, onCancel }) => {
  const [error, setError] = useState(null)

  const handleSuccess = async (formData) => {
    try {
      await onSubmit(formData)
    } catch (err) {
      setError(err)
    }
  }

  return (
    <>
      {mode === "create" ? (
        <AddBusForm onSuccess={handleSuccess} onCancel={onCancel} stations={stations} />
      ) : (
        <EditBusForm bus={bus} onSuccess={handleSuccess} onCancel={onCancel} stations={stations} />
      )}

      {error && <BusErrorHandler error={error} onClose={() => setError(null)} />}
    </>
  )
}

export default BusFormWrapper