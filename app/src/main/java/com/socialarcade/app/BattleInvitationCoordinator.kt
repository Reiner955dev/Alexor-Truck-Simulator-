package com.socialarcade.app

/**
 * In-memory domain coordinator used to test battle invitation race conditions.
 * Production must enforce the same rules transactionally on the backend.
 */
enum class InvitationStatus { PENDING, ACCEPTED, DECLINED, EXPIRED, UNAVAILABLE }

data class BattleInvitation(
    val id: String,
    val senderId: String,
    val receiverId: String,
    val createdAtMillis: Long,
    val expiresAtMillis: Long,
    val status: InvitationStatus = InvitationStatus.PENDING
)

data class InvitationDecision(
    val accepted: Boolean,
    val invitation: BattleInvitation?,
    val reason: String? = null
)

class BattleInvitationCoordinator {
    private val invitations = linkedMapOf<String, BattleInvitation>()
    private val activeBattleByReceiver = mutableMapOf<String, String>()

    @Synchronized
    fun send(invitation: BattleInvitation, nowMillis: Long): BattleInvitation {
        require(invitation.id.isNotBlank())
        require(invitation.senderId.isNotBlank() && invitation.receiverId.isNotBlank())
        require(invitation.senderId != invitation.receiverId)
        expirePending(nowMillis)
        val existing = invitations[invitation.id]
        if (existing != null) return existing
        val initialStatus = when {
            invitation.expiresAtMillis <= nowMillis -> InvitationStatus.EXPIRED
            activeBattleByReceiver[invitation.receiverId] != null -> InvitationStatus.UNAVAILABLE
            else -> InvitationStatus.PENDING
        }
        return invitation.copy(status = initialStatus).also { invitations[it.id] = it }
    }

    @Synchronized
    fun respond(invitationId: String, accept: Boolean, nowMillis: Long): InvitationDecision {
        expirePending(nowMillis)
        val current = invitations[invitationId]
            ?: return InvitationDecision(false, null, "INVITATION_NOT_FOUND")
        if (current.status != InvitationStatus.PENDING) {
            return InvitationDecision(false, current, "INVITATION_NOT_PENDING")
        }
        if (!accept) {
            val declined = current.copy(status = InvitationStatus.DECLINED)
            invitations[invitationId] = declined
            return InvitationDecision(true, declined)
        }
        if (activeBattleByReceiver[current.receiverId] != null) {
            val unavailable = current.copy(status = InvitationStatus.UNAVAILABLE)
            invitations[invitationId] = unavailable
            return InvitationDecision(false, unavailable, "BATTLE_ALREADY_ACTIVE")
        }

        activeBattleByReceiver[current.receiverId] = invitationId
        val accepted = current.copy(status = InvitationStatus.ACCEPTED)
        invitations[invitationId] = accepted
        invitations.entries.toList().forEach { (id, invitation) ->
            if (id != invitationId && invitation.status == InvitationStatus.PENDING &&
                invitation.receiverId == current.receiverId
            ) {
                invitations[id] = invitation.copy(status = InvitationStatus.UNAVAILABLE)
            }
        }
        return InvitationDecision(true, accepted)
    }

    @Synchronized
    fun endBattle(invitationId: String): Boolean {
        val receiverId = invitations[invitationId]?.receiverId ?: return false
        if (activeBattleByReceiver[receiverId] != invitationId) return false
        activeBattleByReceiver.remove(receiverId)
        return true
    }

    @Synchronized
    fun get(invitationId: String): BattleInvitation? = invitations[invitationId]

    @Synchronized
    fun pendingFor(receiverId: String, nowMillis: Long): List<BattleInvitation> {
        expirePending(nowMillis)
        return invitations.values.filter {
            it.receiverId == receiverId && it.status == InvitationStatus.PENDING
        }.sortedBy { it.createdAtMillis }
    }

    @Synchronized
    private fun expirePending(nowMillis: Long) {
        invitations.entries.toList().forEach { (id, invitation) ->
            if (invitation.status == InvitationStatus.PENDING && invitation.expiresAtMillis <= nowMillis) {
                invitations[id] = invitation.copy(status = InvitationStatus.EXPIRED)
            }
        }
    }
}
