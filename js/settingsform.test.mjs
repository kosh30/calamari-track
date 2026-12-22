import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { formCards, formFields, formTexts, readForm } from "./settingsform.mjs"

const widget = JSON.parse(readFileSync(new URL("../manifest.json", import.meta.url))).barWidget
const schema = widget.schema
const byKey = (fields) => Object.fromEntries(fields.map((f) => [f.key, f]))

test("the form shows every setting with its current value or the default", () => {
  const fields = byKey(formFields(schema, { stampReminderMinutes: 1, coreFriday: "08:00-13:00" }))
  assert.equal(fields.stampReminderMinutes.text, "1")
  assert.equal(fields.pollIntervalMinutes.text, "3")
  assert.equal(fields.coreFriday.text, "08:00-13:00")
  assert.equal(fields.finalWarningTime.text, "19:00")
  assert.equal(fields.stampReminderMinutes.label, "Repeat the stamp reminder every (minutes)")
  assert.deepEqual(
    formFields(schema, {}).map((f) => f.key),
    schema.map((f) => f.key),
  )
})

const texts = (changes) =>
  Object.assign(Object.fromEntries(formFields(schema, {}).map((f) => [f.key, f.text])), changes)

test("valid input becomes settings, numbers as numbers", () => {
  const r = readForm(
    schema,
    texts({
      stampReminderMinutes: " 2 ",
      finalWarningTime: "18:30",
      coreFriday: "8:00-13:00",
      coreMonday: "frei",
      webUrl: "https://firma.calamari.io",
    }),
  )
  assert.deepEqual(r.errors, {})
  assert.equal(r.settings.stampReminderMinutes, 2)
  assert.equal(r.settings.finalWarningTime, "18:30")
  assert.equal(r.settings.coreFriday, "8:00-13:00")
  assert.equal(r.settings.coreMonday, "frei")
  assert.equal(r.settings.coreTuesday, "")
  assert.equal(r.settings.webUrl, "https://firma.calamari.io")
})

test("invalid input names what is expected", () => {
  const r = readForm(
    schema,
    texts({
      stampReminderMinutes: "0",
      pollIntervalMinutes: "drei",
      finalWarningTime: "25:00",
      coreFriday: "13:00-08:00",
      webUrl: "firma.calamari.io",
    }),
  )
  assert.equal(r.settings, null)
  assert.deepEqual(r.errors, {
    stampReminderMinutes: "A whole number from 1 to 60",
    pollIntervalMinutes: "A whole number from 1 to 60",
    finalWarningTime: "A time of day like 19:00",
    coreFriday: "Empty, “off” or a core time like 09:00-16:45",
    webUrl: "Empty or an address like https://company.calamari.io",
  })
})

test("the form accepts exactly the core times the reminders read", () => {
  const read = (text) => readForm(schema, texts({ coreFriday: text })).settings
  assert.equal(read("09:00-12:00-17:00"), null)
  assert.equal(read("9:00 - 17:00").coreFriday, "9:00 - 17:00")
})

// A schema of our own, so the grouping is tested on what it does rather than
// on whatever the manifest happens to hold today.
const grouped = [
  { key: "a", label: "A", type: "string", defaultValue: "", group: "second" },
  { key: "b", label: "B", type: "string", defaultValue: "", group: "first" },
  { key: "c", label: "C", type: "string", defaultValue: "", group: "second" },
]
const groups = [
  { key: "first", title: "Erste" },
  { key: "second", title: "Second", description: "Applies to all three" },
  { key: "empty", title: "Leer" },
]

const keysOf = (group) => group.fields.map((f) => f.key)

test("the groups stand in the manifest's order, with their fields", () => {
  const got = formCards(grouped, groups, {})
  assert.deepEqual(
    got.map((g) => g.key),
    ["first", "second"],
  )
  assert.deepEqual(keysOf(got[0]), ["b"])
  assert.deepEqual(keysOf(got[1]), ["a", "c"])
})

test("a group carries its title and its shared explanation", () => {
  const [, second] = formCards(grouped, groups, {})
  assert.equal(second.title, "Second")
  assert.equal(second.description, "Applies to all three")
})

test("a group without fields does not appear", () => {
  assert.ok(!formCards(grouped, groups, {}).some((g) => g.key === "empty"))
})

test("a field without a group is not dropped but lands visibly at the end", () => {
  const stray = grouped.concat([{ key: "d", label: "D", type: "string", defaultValue: "" }])
  const got = formCards(stray, groups, {})
  const last = got[got.length - 1]
  assert.deepEqual(keysOf(last), ["d"])
  assert.ok(last.title.length > 0)
})

test("a group the manifest does not know lands in the same collection", () => {
  const stray = grouped.concat([{ key: "d", label: "D", type: "string", defaultValue: "", group: "weg" }])
  const last = formCards(stray, groups, {}).at(-1)
  assert.deepEqual(keysOf(last), ["d"])
})

test("the fields of a group carry their value as in the flat form", () => {
  const [, second] = formCards(grouped, groups, { a: "gesetzt" })
  assert.equal(second.fields[0].text, "gesetzt")
})

test("the seven core times stand as one group with one shared explanation", () => {
  const core = formCards(schema, widget.groups, {}).find((g) => g.fields.some((f) => f.key === "coreMonday"))
  assert.equal(core.fields.length, 7)
  assert.ok(core.description.length > 0)
  // The explanation moved to the card, so the fields are just the weekdays.
  assert.deepEqual(keysOf(core)[0], "coreMonday")
  assert.equal(core.fields[0].label, "Monday")
})

test("the form's texts stand flat at their field's key", () => {
  const texts = formTexts(grouped, { a: "gesetzt" })
  assert.deepEqual(texts, { a: "gesetzt", b: "", c: "" })
})

test("the texts cover every field, the one without a group too", () => {
  const stray = grouped.concat([{ key: "d", label: "D", type: "string", defaultValue: "x" }])
  assert.deepEqual(Object.keys(formTexts(stray, {})).sort(), ["a", "b", "c", "d"])
})
