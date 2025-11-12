import React, { useState, useEffect } from 'react';
import { requestService } from '../services/apiService';
import './ViewRequests.css';

interface Request {
  id: number;
  requester_name: string;
  requester_email: string;
  requester_department: string;
  manager_name?: string;
  manager_email?: string;
  manager_department?: string;
  approver_name?: string;
  approver_email?: string;
  approver_department?: string;
  subscription_name: string;
  business_unit: string;
  monthly_budget_estimate: number;
  environment: string;
  region: string;
  product_line: string;
  rbac_group_name?: string;
  rbac_group_role?: string;
  hybrid_connectivity: boolean;
  tag_owner: string;
  tag_cost_center: string;
  tag_environment: string;
  tag_project_name: string;
  tag_project_id: string;
  tag_business_impact: string;
  tag_data_sensitivity: string;
  networking_require_hub_peering?: boolean;
  networking_vnet_name?: string;
  networking_address_space?: string;
  policy_assignment_name?: string;
  policy_assignment_type?: string;
  policy_assign_immediately?: boolean;
  managed_identities?: string;
  status: string;
  created_date: string;
  approver_notes?: string;
  [key: string]: string | number | boolean | undefined;
}

interface Request {
  id: number;
  subscription_name: string;
  business_unit: string;
  environment: string;
  product_line: string;
  status: string;
  created_date: string;
  requester_name: string;
  requester_email: string;
  monthly_budget_estimate: number;
}

const ViewRequests: React.FC = () => {
  const [requests, setRequests] = useState<Request[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedRequest, setSelectedRequest] = useState<Request | null>(null);
  const [showRejectModal, setShowRejectModal] = useState(false);
  const [rejectionReason, setRejectionReason] = useState('');
  const [actionLoading, setActionLoading] = useState(false);
  const [sortField, setSortField] = useState<string>('created_date');
  const [sortDirection, setSortDirection] = useState<'asc' | 'desc'>('desc');
  const [isEditingNotes, setIsEditingNotes] = useState(false);
  const [approverNotes, setApproverNotes] = useState('');
  const [notesLoading, setNotesLoading] = useState(false);

  useEffect(() => {
    loadRequests();
  }, []);

  const loadRequests = async () => {
    try {
      setLoading(true);
      const response = await requestService.getRequests();

      if (response.success) {
        setRequests((response.data || []) as Request[]);
      } else {
        setError('Failed to load requests');
      }
    } catch (err) {
      setError('Error loading requests: ' + (err as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const formatDate = (dateString: string) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
      hour12: false
    });
  };

  const getStatusBadge = (status: string) => {
    const statusClass = `status-${status.toLowerCase().replace(/\s+/g, '-')}`;
    return <span className={statusClass}>{status.toUpperCase()}</span>;
  };

  const handleSort = (field: string) => {
    if (sortField === field) {
      setSortDirection(sortDirection === 'asc' ? 'desc' : 'asc');
    } else {
      setSortField(field);
      setSortDirection('asc');
    }
  };

  const sortedRequests = [...requests].sort((a, b) => {
    const aValue = a[sortField as keyof Request];
    const bValue = b[sortField as keyof Request];

    if (aValue === undefined || aValue === null) return 1;
    if (bValue === undefined || bValue === null) return -1;

    let comparison = 0;
    if (typeof aValue === 'string' && typeof bValue === 'string') {
      comparison = aValue.localeCompare(bValue);
    } else if (typeof aValue === 'number' && typeof bValue === 'number') {
      comparison = aValue - bValue;
    } else {
      comparison = String(aValue).localeCompare(String(bValue));
    }

    return sortDirection === 'asc' ? comparison : -comparison;
  });

  const handleApprove = async (requestId: number) => {
    if (!confirm('Are you sure you want to approve this request?')) {
      return;
    }

    setActionLoading(true);
    try {
      const response = await requestService.updateRequestStatus(requestId, 'approved');

      if (response.success) {
        alert('Request approved successfully!');
        await loadRequests();
        setSelectedRequest(null);
      } else {
        alert('Failed to approve request: ' + response.error);
      }
    } catch (err) {
      alert('Error approving request: ' + (err as Error).message);
    } finally {
      setActionLoading(false);
    }
  };

  const handleRejectClick = () => {
    setShowRejectModal(true);
  };

  const handleRejectConfirm = async () => {
    if (!rejectionReason.trim()) {
      alert('Please provide a reason for rejection');
      return;
    }

    if (!selectedRequest) return;

    setActionLoading(true);
    try {
      // Update status to rejected
      const response = await requestService.updateRequestStatus(selectedRequest.id, 'rejected');

      if (response.success) {
        alert(`Request rejected successfully. Reason: ${rejectionReason}`);
        await loadRequests();
        setSelectedRequest(null);
        setShowRejectModal(false);
        setRejectionReason('');
      } else {
        alert('Failed to reject request: ' + response.error);
      }
    } catch (err) {
      alert('Error rejecting request: ' + (err as Error).message);
    } finally {
      setActionLoading(false);
    }
  };

  const handleRejectCancel = () => {
    setShowRejectModal(false);
    setRejectionReason('');
  };

  const handleSaveNotes = async () => {
    if (!selectedRequest) return;

    try {
      setNotesLoading(true);
      const response = await fetch(`http://localhost:3001/api/requests/${selectedRequest.id}/notes`, {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          approver_notes: approverNotes
        }),
      });

      const data = await response.json();

      if (data.success) {
        // Update the selected request
        setSelectedRequest({
          ...selectedRequest,
          approver_notes: approverNotes
        });
        // Update the requests list
        setRequests(requests.map(req =>
          req.id === selectedRequest.id
            ? { ...req, approver_notes: approverNotes }
            : req
        ));
        setIsEditingNotes(false);
      } else {
        setError('Failed to save approver notes');
      }
    } catch (error) {
      console.error('Error saving approver notes:', error);
      setError('Error saving approver notes');
    } finally {
      setNotesLoading(false);
    }
  };

  const handleEditNotes = () => {
    setApproverNotes(selectedRequest?.approver_notes || '');
    setIsEditingNotes(true);
  };

  const handleCancelEditNotes = () => {
    setIsEditingNotes(false);
    setApproverNotes(selectedRequest?.approver_notes || '');
  };

  if (loading) {
    return (
      <div className="view-requests-container">
        <div className="loading-state">
          <div className="spinner"></div>
          <p>Loading requests...</p>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="view-requests-container">
        <div className="error-state">
          <h2>Error</h2>
          <p>{error}</p>
          <button onClick={loadRequests} className="retry-btn">
            Try Again
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="view-requests-container">
      <div className="requests-header">
        <h1>Subscription Requests</h1>
        <button onClick={loadRequests} className="refresh-btn">
          🔄 Refresh
        </button>
      </div>

      {requests.length === 0 ? (
        <div className="empty-state">
          <h3>No requests found</h3>
          <p>There are no subscription requests in the system yet.</p>
        </div>
      ) : (
        <div className="requests-content">
          <div className="requests-summary">
            <div className="summary-card">
              <h3>Total Requests</h3>
              <span className="summary-number">{requests.length}</span>
            </div>
            <div className="summary-card">
              <h3>Pending</h3>
              <span className="summary-number">
                {requests.filter(r => r.status === 'pending').length}
              </span>
            </div>
            <div className="summary-card">
              <h3>Approved</h3>
              <span className="summary-number">
                {requests.filter(r => r.status === 'approved').length}
              </span>
            </div>
          </div>

          <div className="requests-table-container">
            <table className="requests-table">
              <thead>
                <tr>
                  <th onClick={() => handleSort('id')} style={{ cursor: 'pointer' }}>
                    ID {sortField === 'id' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('subscription_name')} style={{ cursor: 'pointer' }}>
                    Subscription Name {sortField === 'subscription_name' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('requester_name')} style={{ cursor: 'pointer' }}>
                    Requester {sortField === 'requester_name' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('business_unit')} style={{ cursor: 'pointer' }}>
                    Business Unit {sortField === 'business_unit' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('environment')} style={{ cursor: 'pointer' }}>
                    Environment {sortField === 'environment' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('region')} style={{ cursor: 'pointer' }}>
                    Region {sortField === 'region' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('product_line')} style={{ cursor: 'pointer' }}>
                    Product Line {sortField === 'product_line' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('monthly_budget_estimate')} style={{ cursor: 'pointer' }}>
                    Budget {sortField === 'monthly_budget_estimate' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('tag_project_name')} style={{ cursor: 'pointer' }}>
                    Project Name {sortField === 'tag_project_name' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('tag_cost_center')} style={{ cursor: 'pointer' }}>
                    Cost Center {sortField === 'tag_cost_center' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('hybrid_connectivity')} style={{ cursor: 'pointer' }}>
                    Hybrid {sortField === 'hybrid_connectivity' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('status')} style={{ cursor: 'pointer' }}>
                    Status {sortField === 'status' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th onClick={() => handleSort('created_date')} style={{ cursor: 'pointer' }}>
                    Created {sortField === 'created_date' && (sortDirection === 'asc' ? '↑' : '↓')}
                  </th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {sortedRequests.map((request) => (
                  <tr key={request.id} onClick={() => {
                    console.log('🔍 Selected request metadata:', {
                      tag_owner: request.tag_owner,
                      tag_project_id: request.tag_project_id,
                      tag_project_name: request.tag_project_name,
                      tag_cost_center: request.tag_cost_center,
                      tag_business_impact: request.tag_business_impact,
                      tag_data_sensitivity: request.tag_data_sensitivity
                    });
                    console.log('📋 Full request object:', request);
                    setSelectedRequest(request);
                  }}>
                    <td>#{request.id}</td>
                    <td className="subscription-name" title={request.subscription_name}>
                      {request.subscription_name}
                    </td>
                    <td title={`${request.requester_name} (${request.requester_email})`}>
                      <div className="requester-info">
                        <span className="name">{request.requester_name}</span>
                        <span className="dept">{request.requester_department}</span>
                      </div>
                    </td>
                    <td>{request.business_unit}</td>
                    <td>
                      <span className={`env-badge ${request.environment}`}>
                        {request.environment?.toUpperCase()}
                      </span>
                    </td>
                    <td>{request.region}</td>
                    <td>{request.product_line}</td>
                    <td>${request.monthly_budget_estimate?.toLocaleString()}</td>
                    <td title={request.tag_project_name}>
                      {request.tag_project_name}
                    </td>
                    <td>{request.tag_cost_center}</td>
                    <td>
                      {request.hybrid_connectivity ? (
                        <span className="hybrid-yes">Yes</span>
                      ) : (
                        <span className="hybrid-no">No</span>
                      )}
                    </td>
                    <td>{getStatusBadge(request.status)}</td>
                    <td>{formatDate(request.created_date)}</td>
                    <td>
                      <button
                        onClick={(e) => {
                          e.stopPropagation();
                          setSelectedRequest(request);
                        }}
                        className="view-btn"
                      >
                        View
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Request Detail Modal */}
      {selectedRequest && (() => {
        console.log('🎯 Modal rendering with selectedRequest:', selectedRequest);
        console.log('🏷️ Modal metadata values:', {
          tag_owner: selectedRequest.tag_owner,
          tag_project_id: selectedRequest.tag_project_id,
          tag_business_impact: selectedRequest.tag_business_impact,
          tag_data_sensitivity: selectedRequest.tag_data_sensitivity
        });
        return (
          <div className="modal-overlay" onClick={() => setSelectedRequest(null)}>
            <div className="modal-content" onClick={(e) => e.stopPropagation()}>
              <div className="modal-header">
                <h2>Request Details - #{selectedRequest.id}</h2>
                <button
                  onClick={() => setSelectedRequest(null)}
                  className="close-btn"
                >
                  ×
                </button>
              </div>
              <div className="modal-body">
                <div className="detail-section">
                  <h3>Basic Information</h3>
                  <div className="detail-grid">
                    <div className="detail-item">
                      <label>Subscription Name:</label>
                      <span>{selectedRequest.subscription_name}</span>
                    </div>
                    <div className="detail-item">
                      <label>Business Unit:</label>
                      <span>{selectedRequest.business_unit}</span>
                    </div>
                    <div className="detail-item">
                      <label>Environment:</label>
                      <span className={`env-badge ${selectedRequest.environment}`}>
                        {selectedRequest.environment?.toUpperCase()}
                      </span>
                    </div>
                    <div className="detail-item">
                      <label>Region:</label>
                      <span>{selectedRequest.region}</span>
                    </div>
                    <div className="detail-item">
                      <label>Product Line:</label>
                      <span>{selectedRequest.product_line}</span>
                    </div>
                    <div className="detail-item">
                      <label>Monthly Budget:</label>
                      <span>${selectedRequest.monthly_budget_estimate?.toLocaleString()}</span>
                    </div>
                    <div className="detail-item">
                      <label>Hybrid Connectivity:</label>
                      <span>{selectedRequest.hybrid_connectivity ? 'Yes' : 'No'}</span>
                    </div>
                    <div className="detail-item">
                      <label>Status:</label>
                      <span>{getStatusBadge(selectedRequest.status)}</span>
                    </div>
                    <div className="detail-item">
                      <label>Created:</label>
                      <span>{formatDate(selectedRequest.created_date)}</span>
                    </div>
                  </div>
                </div>

                <div className="detail-section">
                  <h3>Contact Information</h3>
                  <div className="detail-grid">
                    <div className="detail-item">
                      <label>Requester:</label>
                      <span>{selectedRequest.requester_name} ({selectedRequest.requester_email})</span>
                    </div>
                    <div className="detail-item">
                      <label>Requester Department:</label>
                      <span>{selectedRequest.requester_department}</span>
                    </div>
                    {selectedRequest.manager_name && (
                      <>
                        <div className="detail-item">
                          <label>Manager:</label>
                          <span>{selectedRequest.manager_name} ({selectedRequest.manager_email})</span>
                        </div>
                        <div className="detail-item">
                          <label>Manager Department:</label>
                          <span>{selectedRequest.manager_department}</span>
                        </div>
                      </>
                    )}
                    {selectedRequest.approver_name && (
                      <>
                        <div className="detail-item">
                          <label>Approver:</label>
                          <span>{selectedRequest.approver_name} ({selectedRequest.approver_email})</span>
                        </div>
                        <div className="detail-item">
                          <label>Approver Department:</label>
                          <span>{selectedRequest.approver_department}</span>
                        </div>
                      </>
                    )}
                  </div>
                </div>

                <div className="detail-section">
                  <h3>Tags & Metadata</h3>
                  <div className="detail-grid">
                    <div className="detail-item">
                      <label>Owner:</label>
                      <span>{selectedRequest.tag_owner}</span>
                    </div>
                    <div className="detail-item">
                      <label>Cost Center:</label>
                      <span>{selectedRequest.tag_cost_center}</span>
                    </div>
                    <div className="detail-item">
                      <label>Project Name:</label>
                      <span>{selectedRequest.tag_project_name}</span>
                    </div>
                    <div className="detail-item">
                      <label>Project ID:</label>
                      <span>{selectedRequest.tag_project_id}</span>
                    </div>
                    <div className="detail-item">
                      <label>Business Impact:</label>
                      <span>{selectedRequest.tag_business_impact}</span>
                    </div>
                    <div className="detail-item">
                      <label>Data Sensitivity:</label>
                      <span>{selectedRequest.tag_data_sensitivity}</span>
                    </div>
                  </div>
                </div>

                {(selectedRequest.rbac_group_name || selectedRequest.networking_vnet_name || selectedRequest.policy_assignment_name) && (
                  <div className="detail-section">
                    <h3>Advanced Configuration</h3>
                    <div className="detail-grid">
                      {selectedRequest.rbac_group_name && (
                        <>
                          <div className="detail-item">
                            <label>RBAC Group:</label>
                            <span>{selectedRequest.rbac_group_name}</span>
                          </div>
                          <div className="detail-item">
                            <label>RBAC Role:</label>
                            <span>{selectedRequest.rbac_group_role}</span>
                          </div>
                        </>
                      )}
                      {selectedRequest.networking_vnet_name && (
                        <>
                          <div className="detail-item">
                            <label>VNet Name:</label>
                            <span>{selectedRequest.networking_vnet_name}</span>
                          </div>
                          <div className="detail-item">
                            <label>Address Space:</label>
                            <span>{selectedRequest.networking_address_space}</span>
                          </div>
                          <div className="detail-item">
                            <label>Hub Peering:</label>
                            <span>{selectedRequest.networking_require_hub_peering ? 'Required' : 'Not Required'}</span>
                          </div>
                        </>
                      )}
                      {selectedRequest.policy_assignment_name && (
                        <>
                          <div className="detail-item">
                            <label>Policy Assignment:</label>
                            <span>{selectedRequest.policy_assignment_name}</span>
                          </div>
                          <div className="detail-item">
                            <label>Policy Type:</label>
                            <span>{selectedRequest.policy_assignment_type}</span>
                          </div>
                          <div className="detail-item">
                            <label>Assign Immediately:</label>
                            <span>{selectedRequest.policy_assign_immediately ? 'Yes' : 'No'}</span>
                          </div>
                        </>
                      )}
                    </div>
                  </div>
                )}

                {/* Network Section */}
                {(selectedRequest.address_space_1 || selectedRequest.address_space_2 || selectedRequest.address_space_3) && (
                  <div className="detail-section">
                    <h3>Network</h3>

                    {selectedRequest.address_space_1 && (
                      <div className="detail-grid">
                        <div className="detail-item">
                          <label>Address Space 1:</label>
                          <span>{selectedRequest.address_space_1}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 1a:</label>
                          <span>{selectedRequest.subnet_1a || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 1b:</label>
                          <span>{selectedRequest.subnet_1b || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 1c:</label>
                          <span>{selectedRequest.subnet_1c || 'N/A'}</span>
                        </div>
                      </div>
                    )}

                    {selectedRequest.address_space_2 && (
                      <div className="detail-grid" style={{ marginTop: '1rem' }}>
                        <div className="detail-item">
                          <label>Address Space 2:</label>
                          <span>{selectedRequest.address_space_2}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 2a:</label>
                          <span>{selectedRequest.subnet_2a || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 2b:</label>
                          <span>{selectedRequest.subnet_2b || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 2c:</label>
                          <span>{selectedRequest.subnet_2c || 'N/A'}</span>
                        </div>
                      </div>
                    )}

                    {selectedRequest.address_space_3 && (
                      <div className="detail-grid" style={{ marginTop: '1rem' }}>
                        <div className="detail-item">
                          <label>Address Space 3:</label>
                          <span>{selectedRequest.address_space_3}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 3a:</label>
                          <span>{selectedRequest.subnet_3a || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 3b:</label>
                          <span>{selectedRequest.subnet_3b || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                          <label>Subnet 3c:</label>
                          <span>{selectedRequest.subnet_3c || 'N/A'}</span>
                        </div>
                      </div>
                    )}
                  </div>
                )}

                {selectedRequest.managed_identities && (
                  <div className="detail-section">
                    <h3>Managed Identities</h3>
                    <div className="managed-identities">
                      {JSON.parse(selectedRequest.managed_identities).map((identity: { name: string, role: string }, index: number) => (
                        <div key={index} className="identity-item">
                          <span className="identity-name">{identity.name}</span>
                          <span className="identity-role">{identity.role}</span>
                        </div>
                      ))}
                    </div>
                  </div>
                )}

                <div className="detail-section">
                  <h3>Approver Notes</h3>
                  {isEditingNotes ? (
                    <div className="notes-edit-container">
                      <textarea
                        className="approver-notes-textarea"
                        value={approverNotes}
                        onChange={(e) => setApproverNotes(e.target.value)}
                        placeholder="Add notes about this request..."
                        rows={5}
                      />
                      <div className="notes-actions">
                        <button
                          onClick={handleSaveNotes}
                          className="save-notes-btn"
                          disabled={notesLoading}
                        >
                          {notesLoading ? 'Saving...' : 'Save Notes'}
                        </button>
                        <button
                          onClick={handleCancelEditNotes}
                          className="cancel-notes-btn"
                          disabled={notesLoading}
                        >
                          Cancel
                        </button>
                      </div>
                    </div>
                  ) : (
                    <div className="notes-display-container">
                      <p className="approver-notes-text">
                        {selectedRequest.approver_notes || 'No notes added yet.'}
                      </p>
                      <button
                        onClick={handleEditNotes}
                        className="edit-notes-btn"
                      >
                        {selectedRequest.approver_notes ? 'Edit Notes' : 'Add Notes'}
                      </button>
                    </div>
                  )}
                </div>
              </div>
              <div className="modal-footer">
                {selectedRequest.status?.toLowerCase() === 'pending' && (
                  <div className="action-buttons">
                    <button
                      onClick={() => handleApprove(selectedRequest.id)}
                      className="approve-btn"
                      disabled={actionLoading}
                    >
                      ✓ Approve
                    </button>
                    <button
                      onClick={handleRejectClick}
                      className="reject-btn"
                      disabled={actionLoading}
                    >
                      ✗ Reject
                    </button>
                  </div>
                )}
                <button
                  onClick={() => setSelectedRequest(null)}
                  className="secondary-btn"
                >
                  Close
                </button>
              </div>
            </div>
          </div>
        );
      })()}

      {/* Rejection Modal */}
      {showRejectModal && (
        <div className="modal-overlay" onClick={handleRejectCancel}>
          <div className="modal-content rejection-modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h2>Reject Request</h2>
              <button
                onClick={handleRejectCancel}
                className="close-btn"
              >
                ×
              </button>
            </div>
            <div className="modal-body">
              <p className="rejection-warning">Please provide a reason for rejecting this request:</p>
              <textarea
                className="rejection-reason-input"
                value={rejectionReason}
                onChange={(e) => setRejectionReason(e.target.value)}
                placeholder="Enter rejection reason (required)..."
                rows={5}
                autoFocus
              />
            </div>
            <div className="modal-footer">
              <button
                onClick={handleRejectConfirm}
                className="reject-btn"
                disabled={!rejectionReason.trim() || actionLoading}
              >
                {actionLoading ? 'Rejecting...' : 'Confirm Rejection'}
              </button>
              <button
                onClick={handleRejectCancel}
                className="secondary-btn"
                disabled={actionLoading}
              >
                Cancel
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default ViewRequests;
