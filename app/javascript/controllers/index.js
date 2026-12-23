// Lazy-load controllers from the importmap as their data-controller appears in the DOM.
import { application } from "controllers/application"
import { lazyLoadControllersFrom } from "@hotwired/stimulus-loading"
lazyLoadControllersFrom("controllers", application)
