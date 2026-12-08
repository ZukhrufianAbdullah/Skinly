"""
Test aturan keputusan inferensi rule-v3.

Rule-v3 = argmax softmax atas tepat 4 kelas (combination, dry, normal, oily)
dengan bobot yang sama untuk semua jenis kulit. Tidak ada combination_score,
is_combination, threshold kombinasi, atau rule khusus per label.
"""
import pytest

from app.ml import inference


EXPECTED = ("combination", "dry", "normal", "oily")


def _classify(**probs: float):
    return inference.classify_skin(probs)


def test_argmax_memilih_kombinasi():
    probabilities = {"combination": 0.61, "dry": 0.05, "normal": 0.14, "oily": 0.20}
    result, skin_type, confidence = _classify(**probabilities)

    assert skin_type == "combination"
    assert confidence == pytest.approx(0.61, abs=1e-6)
    assert result == probabilities


def test_argmax_memilih_dry():
    probabilities = {"combination": 0.10, "dry": 0.70, "normal": 0.12, "oily": 0.08}
    _, skin_type, confidence = _classify(**probabilities)

    assert skin_type == "dry"
    assert confidence == pytest.approx(0.70, abs=1e-6)


def test_argmax_memilih_normal():
    probabilities = {"combination": 0.05, "dry": 0.15, "normal": 0.65, "oily": 0.15}
    _, skin_type, confidence = _classify(**probabilities)

    assert skin_type == "normal"
    assert confidence == pytest.approx(0.65, abs=1e-6)


def test_argmax_memilih_oily():
    probabilities = {"combination": 0.08, "dry": 0.20, "normal": 0.12, "oily": 0.60}
    _, skin_type, confidence = _classify(**probabilities)

    assert skin_type == "oily"
    assert confidence == pytest.approx(0.60, abs=1e-6)


def test_probabilitas_dinormalisasi_secara_merata():
    probabilities, skin_type, confidence = _classify(
        combination=0.20, dry=0.40, normal=0.60, oily=0.80
    )

    # Total 2.0 -> bagi sama rata ke 4 kelas, semua label memakai rule yang sama.
    assert skin_type == "oily"
    assert confidence == pytest.approx(0.40, abs=1e-6)
    assert probabilities["combination"] == pytest.approx(0.10, abs=1e-6)
    assert probabilities["dry"] == pytest.approx(0.20, abs=1e-6)
    assert probabilities["normal"] == pytest.approx(0.30, abs=1e-6)
    assert probabilities["oily"] == pytest.approx(0.40, abs=1e-6)


def test_semua_label_simetris_pada_peluang_sama():
    for target in EXPECTED:
        probs = {name: (0.40 if name == target else 0.20) for name in EXPECTED}
        _, skin_type, confidence = _classify(**probs)
        assert skin_type == target
        assert confidence == pytest.approx(0.40, abs=1e-6)


def test_model_3_kelas_ditolak():
    with pytest.raises(ValueError, match="rule-v3"):
        inference.classify_skin({"dry": 0.54, "normal": 0.0, "oily": 0.46})


def test_label_tidak_lengkap_ditolak():
    with pytest.raises(ValueError, match="missing"):
        inference.classify_skin(
            {"combination": 0.1, "dry": 0.4, "normal": 0.5}
        )


def test_label_tambahan_ditolak():
    probabilities = {
        "combination": 0.25,
        "dry": 0.25,
        "normal": 0.25,
        "oily": 0.25,
        "unknown": 0.0,
    }
    with pytest.raises(ValueError, match="extra"):
        inference.classify_skin(probabilities)


def test_ml_info_endpoint(client):
    response = client.get("/api/v1/ml/info")
    assert response.status_code == 200

    data = response.json()
    assert data["rule_version"] == inference.RULE_VERSION
    assert set(data["classes"]) == set(EXPECTED)
    assert data["num_classes"] == len(EXPECTED)
    assert "argmax" in data["decision_rule"]
    assert data["legacy_rule_supported"] is False
    assert "combination_score_threshold" not in data
    assert "combination_score" not in data
