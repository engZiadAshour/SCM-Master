import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from decision_engine import build_decision, build_sorting_command
from alert_service import build_alert
from api_bridge import to_api_inspection


class DecisionContractTests(unittest.TestCase):
    def setUp(self):
        self.base = {
            "inspection_id": "FG-TEST-001",
            "fruit_id": "FG-TEST-001",
            "fruit_type": "orange",
            "condition": "fresh",
            "status": "good",
            "confidence": 0.97,
            "captured_at": "2026-12-01T10:00:00Z",
            "model_version": "test-model",
        }

    def test_fresh_product_is_accepted_and_has_sorting_command(self):
        decision = build_decision(self.base)
        self.assertEqual(decision["decision"], "ACCEPT_BIN")
        command = build_sorting_command(decision)
        self.assertEqual(command["destination"], "ACCEPT_BIN")
        self.assertEqual(command["inspection_id"], "FG-TEST-001")

    def test_spoiled_product_is_rejected(self):
        payload = {**self.base, "condition": "spoiled", "status": "defective", "defect_type": "rotten"}
        decision = build_decision(payload)
        self.assertEqual(decision["decision"], "REJECT_BIN")
        self.assertEqual(decision["defect_type"], "rotten")

    def test_uncertain_product_goes_to_review(self):
        payload = {**self.base, "condition": "uncertain", "needs_review": True}
        decision = build_decision(payload)
        self.assertEqual(decision["decision"], "REVIEW_BIN")
        self.assertTrue(decision["needs_review"])

    def test_contradictory_status_and_condition_go_to_review(self):
        payload = {**self.base, "condition": "spoiled", "status": "good"}
        self.assertEqual(build_decision(payload)["decision"], "REVIEW_BIN")

    def test_string_false_is_not_truthy(self):
        payload = {**self.base, "needs_review": "false"}
        self.assertFalse(build_decision(payload)["needs_review"])

    def test_confidence_out_of_range_is_rejected(self):
        payload = {**self.base, "confidence": 1.5}
        with self.assertRaises(ValueError):
            build_decision(payload)

    def test_missing_inspection_id_is_rejected(self):
        payload = {**self.base, "inspection_id": "", "fruit_id": ""}
        with self.assertRaises(ValueError):
            build_decision(payload)


class AlertAndBackendContractTests(unittest.TestCase):
    def test_accepted_product_has_no_alert(self):
        self.assertIsNone(build_alert({"decision": "ACCEPT_BIN", "inspection_id": "A"}))

    def test_rejected_product_generates_stable_alert_id(self):
        alert = build_alert({
            "decision": "REJECT_BIN",
            "inspection_id": "FG-001",
            "product_id": "FG-001",
            "product_name": "orange",
            "captured_at": "2026-12-01T10:00:00Z",
        })
        self.assertEqual(alert["alert_id"], "FG-001:SPOILED_PRODUCT")
        self.assertEqual(alert["severity"], "HIGH")

    def test_review_decision_maps_to_backend_contract(self):
        inspection = to_api_inspection({
            "inspection_id": "FG-002",
            "product_name": "Orange",
            "decision": "REVIEW_BIN",
            "status": "good",
            "confidence": 0.62,
            "needs_review": "true",
            "captured_at": "2026-12-01T10:00:00Z",
        })
        self.assertEqual(inspection["product_type"], "orange")
        self.assertEqual(inspection["status"], "good")
        self.assertTrue(inspection["needs_review"])
        self.assertEqual(inspection["line_id"], 1)

    def test_rejected_decision_has_required_defect_type(self):
        inspection = to_api_inspection({
            "inspection_id": "FG-003",
            "product_name": "orange",
            "decision": "REJECT_BIN",
            "confidence": 0.99,
        })
        self.assertEqual(inspection["status"], "defective")
        self.assertEqual(inspection["defect_type"], "rotten")


if __name__ == "__main__":
    unittest.main(verbosity=2)
