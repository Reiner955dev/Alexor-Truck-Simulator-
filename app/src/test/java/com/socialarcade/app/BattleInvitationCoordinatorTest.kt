package com.socialarcade.app

import org.junit.Assert.*
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

class BattleInvitationCoordinatorTest {
    private fun invite(id: String, sender: String = "creator-$id", expires: Long = 10_000L, receiver: String = "receiver") =
        BattleInvitation(id, sender, receiver, 100L, expires)

    @Test fun multipleInvitesAreQueuedWithoutDuplicates() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("a"), 200L)
        coordinator.send(invite("b"), 200L)
        coordinator.send(invite("a"), 200L)
        assertEquals(listOf("a", "b"), coordinator.pendingFor("receiver", 200L).map { it.id })
    }

    @Test fun acceptingOneInviteMakesOtherPendingInvitesUnavailable() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("a"), 200L)
        coordinator.send(invite("b"), 200L)
        assertTrue(coordinator.respond("a", true, 300L).accepted)
        assertEquals(InvitationStatus.UNAVAILABLE, coordinator.get("b")?.status)
        assertEquals(InvitationStatus.ACCEPTED, coordinator.get("a")?.status)
    }

    @Test fun concurrentAcceptsCanOnlyCreateOneActiveBattle() {
        val coordinator = BattleInvitationCoordinator()
        val count = 24
        repeat(count) { coordinator.send(invite("invite-$it"), 200L) }
        val ready = CountDownLatch(count)
        val start = CountDownLatch(1)
        val accepted = AtomicInteger(0)
        val pool = Executors.newFixedThreadPool(count)
        repeat(count) { index ->
            pool.submit {
                ready.countDown()
                start.await()
                if (coordinator.respond("invite-$index", true, 300L).accepted) accepted.incrementAndGet()
            }
        }
        assertTrue(ready.await(5, TimeUnit.SECONDS))
        start.countDown()
        pool.shutdown()
        assertTrue(pool.awaitTermination(5, TimeUnit.SECONDS))
        assertEquals("Only one creator invitation may be accepted", 1, accepted.get())
    }

    @Test fun expiredInvitesCannotBeAccepted() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("expired", expires = 500L), 200L)
        val result = coordinator.respond("expired", true, 500L)
        assertFalse(result.accepted)
        assertEquals(InvitationStatus.EXPIRED, coordinator.get("expired")?.status)
    }

    @Test fun declineDoesNotBlockLaterInvitation() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("a"), 200L)
        assertTrue(coordinator.respond("a", false, 300L).accepted)
        coordinator.send(invite("b"), 300L)
        assertTrue(coordinator.respond("b", true, 400L).accepted)
    }


    @Test fun differentCreatorsCanHostBattlesAtTheSameTime() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("a", receiver = "receiver-a"), 200L)
        coordinator.send(invite("b", receiver = "receiver-b"), 200L)
        assertTrue(coordinator.respond("a", true, 300L).accepted)
        assertTrue(coordinator.respond("b", true, 300L).accepted)
    }


    @Test fun invitationsSentDuringActiveBattleAreUnavailable() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("active"), 200L)
        assertTrue(coordinator.respond("active", true, 300L).accepted)

        val late = coordinator.send(invite("late"), 400L)
        assertEquals(InvitationStatus.UNAVAILABLE, late.status)
        assertFalse(coordinator.respond("late", true, 500L).accepted)
    }

    @Test fun endingBattleAllowsANewInvitationForSameCreator() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("first"), 200L)
        assertTrue(coordinator.respond("first", true, 300L).accepted)
        assertTrue(coordinator.endBattle("first"))

        coordinator.send(invite("second"), 400L)
        assertTrue(coordinator.respond("second", true, 500L).accepted)
    }

    @Test fun pendingQueryExpiresOldInvitations() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("short-lived", expires = 500L), 200L)

        assertTrue(coordinator.pendingFor("receiver", 500L).isEmpty())
        assertEquals(InvitationStatus.EXPIRED, coordinator.get("short-lived")?.status)
    }

    @Test fun onlyCurrentBattleCanBeEnded() {
        val coordinator = BattleInvitationCoordinator()
        coordinator.send(invite("a"), 200L)
        coordinator.respond("a", true, 300L)
        assertFalse(coordinator.endBattle("wrong"))
        assertTrue(coordinator.endBattle("a"))
    }
}
